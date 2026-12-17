#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export PATH="$tmp:$PATH" REGISTRY=example.invalid GITHUB_STEP_SUMMARY="$tmp/summary"
export GITHUB_REPOSITORY=example/test GITHUB_RUN_ID=42 GITHUB_RUN_ATTEMPT=1
export SOURCE_SHA=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
export DIGEST=sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
cat > "$tmp/docker" <<'SH'
#!/usr/bin/env bash
set -eu
case "$1 $2" in
  'manifest inspect')
    if [[ $3 == --verbose ]]; then
      printf '{"Descriptor":{"digest":"%s"}}\n' "${REMOTE:-$DIGEST}"
    else
      [[ $3 != */webfetch-api:* || -z ${EXISTS:-} ]] || exit 0
      echo "${ERROR:-no such manifest}" >&2
      exit 1
    fi ;;
  'push '*) echo "digest: $DIGEST size: 123" ;;
  *) exit 2 ;;
esac
SH
chmod +x "$tmp/docker"
./scripts/publish.sh >/dev/null
sed 's/^JX_IMAGE_RECEIPT //' "$GITHUB_STEP_SUMMARY" | jq -es '
  map(.component) == ["websearch-api", "webfetch-api"] and
  all(.[]; .source_sha == env.SOURCE_SHA and .digest == env.DIGEST and
    .image == ("example.invalid/skfskf/" + .component + ":sha-" + .source_sha) and
    .run_id == "42" and .run_attempt == "1")
' >/dev/null
for failure in EXISTS=1 ERROR=unauthorized REMOTE=bad; do
  : > "$GITHUB_STEP_SUMMARY"
  if env "$failure" ./scripts/publish.sh >/dev/null 2>&1 || [[ -s "$GITHUB_STEP_SUMMARY" ]]; then
    echo "Accepted invalid publication with $failure" >&2
    exit 1
  fi
done
