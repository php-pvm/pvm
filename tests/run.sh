#!/usr/bin/env bash
# Runs pvm's end-to-end test in a throwaway container for each release named.
#
#   tests/run.sh [IMAGE ...]
#
# With no IMAGE it tests every release packages.sury.org supports, plus one it
# doesn't, where `pvm repo` must refuse. Needs Docker and network access.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")

if (($# == 0)); then
  set -- debian:bookworm debian:trixie ubuntu:22.04 ubuntu:24.04 ubuntu:26.04 debian:sid
fi

failed=()
for image in "$@"; do
  # Releases packages.sury.org doesn't publish for: pvm repo must refuse them.
  case $image in
    debian:sid | debian:unstable) mode=refused ;;
    *) mode=full ;;
  esac
  tag=pvm-test:${image//[^a-zA-Z0-9.]/-}
  printf '\n=== %s (%s)\n' "$image" "$mode"
  docker build --quiet --build-arg BASE="$image" --tag "$tag" "$here" >/dev/null
  if docker run --rm --env MODE="$mode" --volume "$root:/opt/pvm:ro" "$tag" \
    bash /opt/pvm/tests/scenario.sh; then
    printf '=== %s: passed\n' "$image"
  else
    printf '=== %s: FAILED\n' "$image"
    failed+=("$image")
  fi
  docker rmi "$tag" >/dev/null || true
done

if ((${#failed[@]})); then
  printf '\nFailed: %s\n' "${failed[*]}"
  exit 1
fi
printf '\nAll passed: %s\n' "$*"
