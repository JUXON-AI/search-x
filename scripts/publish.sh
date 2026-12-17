#!/usr/bin/env bash
set -euo pipefail
[[ "$SOURCE_SHA" =~ ^[0-9a-f]{40}$ ]]
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
services=(websearch-api webfetch-api)

# Check both tags before the first write. Auth and network errors must not be
# mistaken for a missing manifest. Never overwrite a partially published pair.
for component in "${services[@]}"; do
  image="$REGISTRY/skfskf/$component:sha-$SOURCE_SHA"
  if docker manifest inspect "$image" >/dev/null 2>"$tmp/error" ||
      ! grep -Eiq 'no such manifest|manifest unknown' "$tmp/error"; then
    echo "Cannot confirm a new immutable tag for $image" >&2
    exit 1
  fi
done

for component in "${services[@]}"; do
  image="$REGISTRY/skfskf/$component:sha-$SOURCE_SHA"
  docker push "$image" 2>&1 | tee "$tmp/push" >&2
  digest=$(sed -nE 's/^.*digest:[[:space:]]*(sha256:[0-9a-f]{64})[[:space:]]+size:.*$/\1/p' "$tmp/push" | tail -n 1)
  [[ "$digest" =~ ^sha256:[0-9a-f]{64}$ ]] || { echo "Missing push digest for $component" >&2; exit 1; }
  remote=$(docker manifest inspect --verbose "$image" | jq -er '.Descriptor.digest')
  [[ "$remote" == "$digest" ]] || { echo "Digest mismatch for $component" >&2; exit 1; }
  receipt=$(jq -cn --arg repository "$GITHUB_REPOSITORY" --arg source_sha "$SOURCE_SHA" \
    --arg component "$component" --arg image "$image" --arg digest "$digest" \
    --arg run_id "$GITHUB_RUN_ID" --arg run_attempt "$GITHUB_RUN_ATTEMPT" \
    '{$repository,$source_sha,$component,$image,$digest,$run_id,$run_attempt}')
  printf 'JX_IMAGE_RECEIPT %s\n' "$receipt" | tee -a "$GITHUB_STEP_SUMMARY"
done
