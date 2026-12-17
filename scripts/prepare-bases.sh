#!/usr/bin/env bash
# Use the Docker Engine store on the selected runner. Pass a local tag to the
# Docker driver so BuildKit does not re-resolve an ACR digest on a cache hit.
set -euo pipefail
dockerfile=${1:?expected Dockerfile}
# Some runners select an isolated docker-container builder by default.
# Verify the local driver explicitly before preparing names only it can see.
driver=$(docker buildx inspect default | awk '$1=="Driver:" { print $2 }')
[[ "$driver" == docker ]] || { echo 'Docker Engine builder required for local bases' >&2; exit 1; }
platform=linux/amd64
for name in BUILDER_BASE RUNTIME_BASE; do
  base=$(awk -v prefix="$name=" '$1=="ARG" && index($2,prefix)==1 {print substr($2,length(prefix)+1)}' "$dockerfile")
  [[ "$base" =~ ^registry\.cn-hangzhou\.aliyuncs\.com/skfskf/dev:[A-Za-z0-9._-]+@sha256:[0-9a-f]{64}$ ]] || exit 1
  if docker image inspect --platform "$platform" "$base" >/dev/null 2>&1; then
    echo "Using cached base $base"
  else
    echo "Pulling missing base $base"
    docker image pull --platform "$platform" "$base"
  fi
  local_base="localhost/jx-build-base:sha256-${base##*:}"
  docker image tag "$base" "$local_base"
  printf '%s=%s\n' "$name" "$local_base" >> "$GITHUB_ENV"
done
