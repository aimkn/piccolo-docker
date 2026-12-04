#!/bin/sh
set -eu

# 无图形会话的容器使用 NVIDIA EGL 库作为 Vulkan ICD，不修改宿主机文件。
icd_source=/etc/vulkan/icd.d/nvidia_icd.json
icd_target=/tmp/mineru-nvidia-egl-icd.json
sed 's/libGLX_nvidia\.so\.0/libEGL_nvidia.so.0/g' "$icd_source" > "$icd_target"
export VK_ICD_FILENAMES="$icd_target"

exec "$@"
entrypoint.sh