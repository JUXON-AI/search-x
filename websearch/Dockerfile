ARG BUILDER_BASE=registry.cn-hangzhou.aliyuncs.com/skfskf/dev:golang_1.26.10-alpine@sha256:95086244f14745c3afe829d2d46d6d34739dc6850ebef3994b2c1fa6a6f6bbb9
ARG RUNTIME_BASE=registry.cn-hangzhou.aliyuncs.com/skfskf/dev:debian_bookworm-slim@sha256:8af0e5095f9964007f5ebd11191dfe52dcb51bf3afa2c07f055fc5451b78ba0e

FROM ${BUILDER_BASE} AS builder
WORKDIR /src
ENV GOWORK=off GOPROXY=https://goproxy.cn,direct GOSUMDB=sum.golang.google.cn
COPY runtime/go.mod runtime/go.sum runtime/
COPY websearch/go.mod websearch/go.sum websearch/
RUN cd websearch && go mod download
COPY runtime runtime
COPY websearch websearch
RUN cd websearch && CGO_ENABLED=0 GOOS=linux go build -mod=readonly -trimpath -ldflags="-s -w" -o /out/websearch-api ./cmd/websearch-api

FROM ${RUNTIME_BASE}
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates chromium fonts-noto-cjk tini && apt-get clean && \
    useradd --create-home --uid 10001 websearch && mkdir -p /data/profiles /data/manifests /data/debug /var/log/websearch-api && chown -R websearch:websearch /data /var/log/websearch-api
COPY --from=builder /out/websearch-api /usr/local/bin/websearch-api
COPY websearch/config.yaml /etc/websearch/config.yaml
USER websearch
EXPOSE 8080
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["/usr/local/bin/websearch-api", "-config", "/etc/websearch/config.yaml"]
