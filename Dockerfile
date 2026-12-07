# syntax=docker/dockerfile:1

ARG VERSION=0.72.0

FROM alpine:3.21 AS builder
ARG VERSION
ARG TARGETPLATFORM
RUN apk add --no-cache wget \
    && case "${TARGETPLATFORM}" in \
        linux/amd64) PLATFORM=amd64 ;; \
        linux/arm64) PLATFORM=arm64 ;; \
        linux/arm/v7) PLATFORM=arm ;; \
        *) echo "unsupported platform: ${TARGETPLATFORM}" && exit 1 ;; \
    esac \
    && wget https://github.com/fatedier/frp/releases/download/v${VERSION}/frp_${VERSION}_linux_${PLATFORM}.tar.gz \
    && tar xzf frp_${VERSION}_linux_${PLATFORM}.tar.gz \
    && mv frp_${VERSION}_linux_${PLATFORM}/frps /frps

FROM alpine:3.21
ARG VERSION
ENV TZ=Asia/Shanghai

RUN apk add --no-cache tzdata \
    && ln -snf /usr/share/zoneinfo/${TZ} /etc/localtime \
    && echo ${TZ} > /etc/timezone \
    && addgroup -S frp && adduser -S frp -G frp \
    && mkdir /frp && chown -R frp:frp /frp

COPY --from=builder /frps /frp/frps
COPY frps.toml /frp/frps.toml

WORKDIR /frp
USER frp

EXPOSE 7000 7500 80 443

CMD ["/frp/frps", "-c", "/frp/frps.toml"]
