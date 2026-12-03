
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