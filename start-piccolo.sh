#!/usr/bin/env bash
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="${1:-$root/dist/piccolo-runtime/llama-piccolo-v1-bin-ubuntu-x64.tar.gz}"
model="${PICCOLO_MODEL:-$root/agentscope-ai/Piccolo-4B-Q4_K_M/Piccolo-4B-Q4_K_M.gguf}"
port="${PICCOLO_PORT:-8080}"

if [[ ! -f "$model" ]]; then
  printf '找不到模型文件：%s\n' "$model" >&2
  exit 1
fi

if [[ ! -f "$archive" ]]; then
  printf '找不到运行时包：%s\n' "$archive" >&2
  exit 1
fi

runtime_dir="$(mktemp -d "${TMPDIR:-/tmp}/piccolo-runtime.XXXXXXXX")"
server_pid=

cleanup() {
  if [[ -n "$server_pid" ]]; then
    kill -TERM "$server_pid" 2>/dev/null || true
    wait "$server_pid" 2>/dev/null || true
  fi
  rm -rf -- "$runtime_dir"
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

tar -xzf "$archive" -C "$runtime_dir"
log_args=()
if [[ -n "${PICCOLO_LOG_VERBOSITY:-}" ]]; then
  log_args=(-lv "$PICCOLO_LOG_VERBOSITY")
fi

"$runtime_dir/llama-server" \
  "${log_args[@]}" \
  --host 127.0.0.1 \
  --port "$port" \
  --model "$model" \
  --alias piccolo \
  --ctx-size 2048 \
  --parallel 1 \
  --gpu-layers "${PICCOLO_GPU_LAYERS:-0}" \
  --batch-size 2048 \
  --ubatch-size 2048 \
  --no-cache-prompt \
  --cache-ram 0 \
  --no-context-shift &
server_pid=$!
status=0
wait "$server_pid" || status=$?
server_pid=
exit "$status"
