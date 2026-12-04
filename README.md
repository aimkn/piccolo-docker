
## 环境配置

```bash
uv python install 3.12
uv venv --python 3.12
source .venv/bin/activate

uv pip install cmake ninja

source .venv/bin/activate
python scripts/piccolo_runtime.py build --target ubuntu-x64

python scripts/test_piccolo_runtime.py \
  --archive dist/piccolo-runtime/llama-piccolo-v1-bin-ubuntu-x64.tar.gz \
  --flash agentscope-ai/QwenPaw-Flash-2B-Q4_K_M/QwenPaw-flash-2B-20260330-q4.gguf --piccolo agentscope-ai/Piccolo-4B-Q4_K_M/Piccolo-4B-Q4_K_M.gguf \
  --gpu-layers auto
  
  
  
https://github.com/agentscope-ai/QwenPaw/blob/main/plugins/provider/local-llamacpp/PICCOLO.md
```

## 实际运行脚本

```bash
# 1. 设置路径并确认构建目标
cd /home/mac/workspace/github/piccolo

target=ubuntu-x64
work="$PWD/var/piccolo-runtime-build"
source_dir="$work/llama.cpp"
build_dir="$work/build"
output_dir="$PWD/dist/piccolo-runtime"

python3 scripts/piccolo_runtime.py matrix --target "$target"

2. 拉取 llama.cpp 并应用补丁

export http_proxy="socks5h://127.0.0.1:10808"
export https_proxy="socks5h://127.0.0.1:10808"
export all_proxy="socks5h://127.0.0.1:10808"

PYTHONPATH="$PWD/scripts" python3 -c '
from pathlib import Path
import sys
from piccolo_runtime import prepare

print(prepare(Path(sys.argv[1])))
' "$work"

# 3. 配置 CMake

cmake -S "$source_dir" -B "$build_dir" \
  -DCMAKE_BUILD_TYPE=Release \
  -DGGML_NATIVE=OFF \
  -DLLAMA_BUILD_UI=OFF \
  -DLLAMA_USE_PREBUILT_UI=OFF \
  -DLLAMA_OPENSSL=OFF \
  -DGGML_BACKEND_DL=ON \
  -DBUILD_SHARED_LIBS=ON \
  -DGGML_CPU_ALL_VARIANTS=ON \
  -DCMAKE_BUILD_WITH_INSTALL_RPATH=ON \
  '-DCMAKE_INSTALL_RPATH=$ORIGIN'

# 4. 编译

cmake --build "$build_dir" --config Release --parallel 12 \
  --target llama-server llama-quantize test-piccolo-layout

# 5. 打包并校验

PYTHONPATH="$PWD/scripts" python3 -c '
from pathlib import Path
import sys
from piccolo_runtime import package

target, build_dir, source_dir, output_dir = sys.argv[1:]
package(target, Path(build_dir), Path(source_dir), Path(output_dir))
' "$target" "$build_dir" "$source_dir" "$output_dir"

# 6
```

## Docker 两阶段构建

在仓库根目录执行以下命令。每组第一条命令编译 llama.cpp、应用仓库补丁并生成运行时归档和 SHA-256 文件。第二条命令构建部署时使用的运行环境镜像。

### CPU

```bash
bash docker/build-llama/build.sh cpu
bash docker/build-runtime/build.sh cpu
```

### Vulkan

```bash
bash docker/build-llama/build.sh vulkan
bash docker/build-runtime/build.sh vulkan
```

### 默认 CUDA（Ubuntu 24.04 / CUDA 12.5.1）

```bash
bash docker/build-llama/build.sh cuda
bash docker/build-runtime/build.sh cuda
```

归档输出到 `dist/piccolo-runtime/cuda-ubuntu2404/`。

### 备用 CUDA（Ubuntu 22.04 / CUDA 12.2.2）

```bash
bash docker/build-llama/build.sh cuda-ubuntu2204
bash docker/build-runtime/build.sh cuda-ubuntu2204
```

归档输出到 `dist/piccolo-runtime/`，与 CPU 和 Vulkan 使用同一个输出目录，各自的包名不同。

### 构建全部环境

```bash
bash docker/build-llama/build.sh all
bash docker/build-runtime/build.sh all
```

编译默认使用 12 路并行，可通过 `PICCOLO_BUILD_JOBS` 调整。例如用 8 路并行编译 Vulkan 版：

```bash
PICCOLO_BUILD_JOBS=8 bash docker/build-llama/build.sh vulkan
```

### 使用 HTTP 代理

从仓库根目录执行。将示例中的地址换成构建容器能访问的 HTTP 代理地址。

```bash
export HTTP_PROXY=http://proxy.example.com:7890
export HTTPS_PROXY="$HTTP_PROXY"
export NO_PROXY=localhost,127.0.0.1

bash docker/build-llama/build.sh vulkan
bash docker/build-runtime/build.sh vulkan
```

构建步骤安装依赖时会读取代理，编译容器也会用它拉取 llama.cpp 源码。代理在宿主机上时，请使用容器可访问的宿主机地址。容器里的 `127.0.0.1` 指向容器自身。若卡在拉取 `FROM` 基础镜像的步骤，需要为 Docker daemon 或独立的 BuildKit 构建器配置代理。
