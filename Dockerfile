FROM python:3.12-slim

# ffmpeg decodes the uploads; without it /transcribe fails with FileNotFoundError
RUN apt-get update \
    && apt-get install -y --no-install-recommends ffmpeg curl \
    && rm -rf /var/lib/apt/lists/*

COPY --from=ghcr.io/astral-sh/uv:latest /uv /usr/local/bin/uv

# CPU-only PyTorch: the default PyPI build for linux/amd64 pulls in several GB of CUDA
# libraries that are dead weight in a container without a GPU. Do not add PyPI as an
# extra index here, or the resolver picks the CUDA wheel again and the image triples.
RUN uv pip install --system --no-cache \
    --index-url https://download.pytorch.org/whl/cpu \
    torch torchaudio

# transformers is pinned to a main-branch commit until a release supports cohere_asr_v2
ARG TRANSFORMERS_COMMIT=123372edf85b624e952e3720df1d5ea2a502fce9
RUN uv pip install --system --no-cache \
    "transformers @ https://github.com/huggingface/transformers/archive/${TRANSFORMERS_COMMIT}.tar.gz" \
    accelerate numpy soundfile starlette uvicorn python-multipart websockets

# Weights live in a volume rather than the image: it keeps the image ~1 GB smaller and
# the build fast. The first start downloads them once, then the volume caches them.
ENV HF_HOME=/models \
    HF_HUB_DISABLE_PROGRESS_BARS=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app
COPY server.py index.html ./

EXPOSE 8777
CMD ["python", "server.py", "--host", "0.0.0.0", "--port", "8777"]
