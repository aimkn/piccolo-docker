#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

case "${1:-}" in
  cpu|vulkan|cuda|cuda-ubuntu2204)
    targets=("$1")
    ;;
  all)
    targets=(cpu vulkan cuda cuda-ubuntu2204)
    ;;
  *)
    printf '用法：bash %s {cpu|vulkan|cuda|cuda-ubuntu2204|all}\n' "$0" >&2
    exit 2
    ;;
esac

for target in "${targets[@]}"; do
  docker compose -f "$script_dir/compose.build.yaml" run --rm --build "$target"
done
