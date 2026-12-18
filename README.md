# cohere-transcribe-ui

A local web UI for the [Cohere Transcribe 2](https://huggingface.co/CohereLabs/cohere-transcribe-2.0) speech recognition models: [Nano](https://huggingface.co/CohereLabs/cohere-transcribe-2.0-nano) (450M) and Full (2B).

Here's [background on this project](https://simonwillison.net/2026/Dec/7/transcribe-2/) and [a video demo on YouTube](https://www.youtube.com/watch?v=Zru_YHvgCFM).

## Requirements

- Python 3.11+ (tested on 3.12, 3.14 and 3.15) and [uv](https://docs.astral.sh/uv/)
- `ffmpeg` on your `PATH`
- An Apple Silicon Mac or NVIDIA GPU is recommended; CPU works but is slower

## Install

The models need the `main` branch of `transformers` until the next release:

```bash
uv venv --python=3.12
uv pip install "transformers[torch,audio] @ git+https://github.com/huggingface/transformers" \
  starlette uvicorn python-multipart websockets
```

## Run

```bash
.venv/bin/python server.py
```

Then open http://127.0.0.1:8777/

This serves the Nano model only (a 0.9 GB download the first time).

Options:

- `--full` - also load the Full 2B model (a 4.3 GB download the first time). This adds a model picker and a *Compare models* button. The Full model loads in the background and becomes selectable when ready.
- `--host` - address to listen on (default `127.0.0.1`)
- `--port` - port to listen on (default `8777`)

The device is picked automatically: Apple Silicon GPU (MPS), then CUDA, then CPU.
The startup log says which one it chose. There is no flag to override it.

On an NVIDIA box, `CUDA_VISIBLE_DEVICES= python server.py` falls back to CPU. On
Apple Silicon there is no equivalent: PyTorch has no environment variable that
hides MPS, so forcing CPU means editing `pick_device` in `server.py` or using the
Docker image below, which is CPU-only. Note that bfloat16 weights are far slower
than float32 on CPU, which `load_model` already accounts for.

## Docker

Runs the Nano model on CPU, no local Python or `ffmpeg` needed:

```bash
docker compose up -d
```

Then open http://127.0.0.1:8777/

The weights (~1 GB) download on first start into the `hf-models` volume, so later
starts are fast. `docker compose logs -f` shows the progress; the container reports
healthy once the model is loaded.

The container is CPU-only: the image ships the CPU build of PyTorch, and neither
MPS nor CUDA is reachable from it. Expect transcription to be several times slower
than running on the host with a GPU.

Give the Docker engine **at least 8 GB of RAM**. The model keeps the whole decoded
recording in memory, and a long upload peaks near 4 GB: with less, the kernel
OOM-kills the process mid-request and the upload fails without a response. On
Docker Desktop that is Settings > Resources; on colima, `colima start --memory 8`.

Set `HF_TOKEN` in a `.env` file next to `docker-compose.yml` to avoid the Hugging
Face rate limit on the first download.

## Using it

- **Transcribe a file**: drop an audio or video file on the page (or use *Choose file*), pick a language and mode (and a model, with `--full`), then click *Transcribe*.
- **Record**: *Record from microphone* records a clip, then transcribes it when you stop.
- **Live transcription**: transcribes as you speak. Text updates about every 0.3s, corrections flash, and text turns solid once committed after a pause.
- **Compare models** (with `--full`): runs Nano and Full on the same audio and highlights where the transcripts differ.
- With *Word timestamps* on, click any word (or table row) to play from that point. Download the result as SRT or JSON.

Language can be set or auto-detected; pick it explicitly for clips under about 4 seconds. *Verbatim* keeps fillers like "uh"; *Clean* removes them.

## Using it from other devices

Browsers only allow microphone access over HTTPS (or on localhost). With [Tailscale](https://tailscale.com/), you can serve it over HTTPS to your tailnet:

```bash
tailscale serve --bg --https=8777 http://127.0.0.1:8777
```

Then open `https://<your-machine>.<your-tailnet>.ts.net:8777/`. Stop serving with `tailscale serve --https=8777 off`.

## License

Apache 2.0, see [LICENSE](LICENSE). The Cohere Transcribe 2 models are also released under Apache 2.0.

## Screenshot

![Screenshot of the Cohere Transcribe 2 web page after a live transcription. A dashed drop zone reads "Drop an audio or video file here" with Choose file, Record from microphone and Live transcription buttons. Below are dropdowns set to Model: Nano (450M), Language: Auto-detect and Mode: Verbatim (keep fillers), a checked Word timestamps box, and Transcribe and Compare models buttons. An audio player holds the 6-second recording, a status line reads "Live: 6.6s of audio, 1 committed segment(s)", and the transcript says "This is a quick demo of live transcription." Copy text, Download SRT and Download JSON buttons sit above a collapsed Details section and a Word timestamps table, which starts with a 1.28 second pause followed by "This" from 1.28 to 1.73 seconds, "is" from 1.81 to 1.95 and "a" from 1.95 to 2.07.](cohere-transcribe-ui.webp)
