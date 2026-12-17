ARG BUILDER_BASE=registry.cn-hangzhou.aliyuncs.com/skfskf/dev:golang_1.26.10-alpine@sha256:95086244f14745c3afe829d2d46d6d34739dc6850ebef3994b2c1fa6a6f6bbb9
ARG RUNTIME_BASE=registry.cn-hangzhou.aliyuncs.com/skfskf/dev:debian_bookworm-slim@sha256:8af0e5095f9964007f5ebd11191dfe52dcb51bf3afa2c07f055fc5451b78ba0e

FROM ${BUILDER_BASE} AS builder
WORKDIR /src
ENV GOWORK=off GOPROXY=https://goproxy.cn,direct GOSUMDB=sum.golang.google.cn
COPY runtime/go.mod runtime/go.sum runtime/
COPY webfetch/go.mod webfetch/go.sum webfetch/
RUN cd webfetch && go mod download
COPY runtime runtime
COPY webfetch webfetch
RUN cd webfetch && CGO_ENABLED=0 GOOS=linux go build -mod=readonly -trimpath -ldflags="-s -w" -o /out/webfetch-api ./cmd/webfetch-api

FROM ${RUNTIME_BASE}
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates chromium fonts-noto-cjk tini && apt-get clean && \
    useradd --create-home --uid 10001 webfetch && mkdir -p /data/profile /var/log/webfetch-api && chown -R webfetch:webfetch /data /var/log/webfetch-api
COPY --from=builder /out/webfetch-api /usr/local/bin/webfetch-api
COPY webfetch/config.yaml /etc/webfetch/config.yaml
USER webfetch
EXPOSE 8081
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["/usr/local/bin/webfetch-api", "-config", "/etc/webfetch/config.yaml"]
