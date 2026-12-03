#!/usr/bin/env bash
set -euo pipefail

python3 - "${PICCOLO_PORT:-8080}" <<'PY'
import json
import math
import sys
from time import perf_counter
from urllib.request import Request, urlopen

base_url = f"http://127.0.0.1:{sys.argv[1]}"


def request(path, payload=None):
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    req = Request(
        base_url + path,
        data=data,
        headers={"Content-Type": "application/json"},
    )
    with urlopen(req, timeout=300) as response:
        return json.load(response)


models = request("/v1/models")["data"]
modalities = models[0]["architecture"]["output_modalities"]
assert "decisions" in modalities, f"模型未报告决策能力，实际输出类型为 {modalities}"

started_at = perf_counter()
result = request("/v1/systemone", {
    "state": "A user requests the total in a CSV file. No file changes are requested.",
    "questions": {
        "action": {
            "type": "choice",
            "instructions": "Select the next action.",
            "criteria": {
                "read": "Read the CSV",
                "delete": "Delete the CSV",
            },
        },
        "keep": {
            "type": "noul",
            "instructions": "Keep the user's request in context?",
        },
    },
})
elapsed_ms = (perf_counter() - started_at) * 1000

action = result["answers"]["action"]
probabilities = action["probabilities"]
assert set(probabilities) == {"read", "delete"}, f"选项不匹配：{probabilities}"
assert all(math.isfinite(p) and 0 <= p <= 1 for p in probabilities.values())
assert math.isclose(sum(probabilities.values()), 1, rel_tol=0, abs_tol=1e-5)
assert action["choice"] == max(probabilities, key=probabilities.get)
assert 0 <= result["answers"]["keep"]["noul"] <= 1
assert result["usage"]["output_tokens"] == 0

print(json.dumps(result, ensure_ascii=False, indent=2))
print(f"决策请求耗时：{elapsed_ms:.2f} ms")
print("Piccolo 决策测试通过")
PY
