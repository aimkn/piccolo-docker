ARG BUILDER_IMAGE=ubuntu:24.04
FROM ${BUILDER_IMAGE}

ARG WITH_VULKAN=0

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential ca-certificates cmake git python3 tar gzip \
    && if [ "$WITH_VULKAN" = 1 ]; then \
        apt-get install -y --no-install-recommends libvulkan-dev glslc spirv-headers; \
    fi \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /workspace
