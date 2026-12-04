#!/usr/bin/env bash
set -euo pipefail

model="${PICCOLO_MODEL:-/models/Piccolo-4B-Q4_K_M/Piccolo-4B-Q4_K_M.gguf}"
bundle="${PICCOLO_BUNDLE:-}"

if [[ -z "$bundle" ]]; then
  case "$(uname -m)" in
    x86_64) target=ubuntu-x64 ;;
    aarch64) target=ubuntu-arm64 ;;
    *)
      printf '当前架构没有默认的 CPU 运行时包。\n' >&2
      exit 1
      ;;
  esac
  bundle="/artifacts/llama-piccolo-v1-bin-$target.tar.gz"
fi

if [[ ! -r "$model" || ! -f "$model" ]]; then
  printf '找不到可读取的模型文件：%s\n' "$model" >&2
  exit 1
fi

if [[ -d "$bundle" ]]; then
  runtime_dir="$bundle"
elif [[ -f "$bundle" && -r "$bundle" ]]; then
  mkdir -p /run/piccolo
  runtime_dir="$(mktemp -d /run/piccolo/runtime.XXXXXXXX)"
  tar -xzf "$bundle" -C "$runtime_dir"
else
  printf '找不到运行时归档或解压目录：%s\n' "$bundle" >&2
  exit 1
fi

if [[ ! -x "$runtime_dir/llama-server" ]]; then
  printf '运行时目录中没有可执行的 llama-server：%s\n' "$runtime_dir" >&2
  exit 1
fi

log_args=()
if [[ -n "${PICCOLO_LOG_VERBOSITY:-}" ]]; then
  log_args=(-lv "$PICCOLO_LOG_VERBOSITY")
fi

thread_args=()
if [[ -n "${PICCOLO_THREADS:-}" ]]; then
  thread_args=(--threads "$PICCOLO_THREADS" --threads-batch "$PICCOLO_THREADS")
fi

exec "$runtime_dir/llama-server" \
  "${log_args[@]}" \
  "${thread_args[@]}" \
  --host 0.0.0.0 \
  --port 8080 \
  --model "$model" \
  --alias piccolo \
  --ctx-size 2048 \
  --parallel 1 \
  --gpu-layers "${PICCOLO_GPU_LAYERS:-0}" \
  --batch-size 2048 \
  --ubatch-size 2048 \
  --no-cache-prompt \
  --cache-ram 0 \
  --no-context-shift
