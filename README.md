# trt-deploy-bot

A build repository for containerized **ONNX → TensorRT engine** conversion.

It bundles NVIDIA's `trtexec` and the TensorRT runtime libraries into a Docker image so
that engine conversion runs the exact same way on any GPU host or CI/CD environment —
without installing TensorRT on the host itself.

> Originally built to port an Ubuntu-container workflow (including building Windows-target
> TRT engines) into our internal operations (aivops) environment.

## Features

- **`trtexec` bundled** — convert ONNX → TRT engines with nothing but the container
- **Multiple version targets** — one Dockerfile per TensorRT / CUDA combination
- **Cross-target builds** — Linux container ships the Windows builder resource (`*_win.so`)
- **GPU runtime ready** — `docker-compose` wires up the NVIDIA GPU out of the box
- **Shape inspection helper** — `get_shape.py` prints ONNX input tensor shapes

## Repository Layout

| File | Description |
|------|-------------|
| `Dockerfile` | Default build — TensorRT **10.8.0.43** + CUDA **12.8** (Ubuntu 22.04) |
| `Dockerfile_10.8.0.43_cu.12.2` | TensorRT 10.8.0.43 + CUDA **12.2** |
| `Dockerfile_10.13.3.9` | TensorRT **10.13.3.9** + CUDA 12.8 — explicit Ada Lovelace / Blackwell support |
| `docker-compose.yml` | Local run definition with GPU runtime and volume mounts |
| `get_shape.py` | Prints input tensor names and shapes of an ONNX model |
| `bitbucket-pipelines.yml` | Release-registration pipeline (ops-bot integration) |

## Prerequisites

### TensorRT archive

Downloading TensorRT requires an authenticated NVIDIA login token, so it **cannot be
fetched automatically in CI/CD**. Download and extract the tarball on the host ahead of
time, then place it in the build context using the directory layout each Dockerfile
expects:

```text
TensorRT-10.8.0.43/
├── include/
├── bin/trtexec
├── lib/
└── tmp/                       # 700MB+ static libraries, pre-moved on the host
    ├── libnvinfer_builder_resource.so.10.8.0
    ├── libnvinfer_builder_resource_win.so.10.8.0
    ├── libnvinfer_lean_static.a
    └── libnvinfer_static.a
```

> The exact list of static libraries under `tmp/` differs per version — use the `COPY`
> directives at the top of each Dockerfile as the source of truth. The (commented-out)
> download URLs are kept inline in each Dockerfile for reference.

### Host requirements

- NVIDIA GPU and driver
- Docker + [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html)

## Building the Image

```bash
# Default (TRT 10.8.0.43 / CUDA 12.8)
docker build -t trt-deploy-bot:10.8.0.43_cuda12.8 .

# CUDA 12.2 variant
docker build -f Dockerfile_10.8.0.43_cu.12.2 -t trt-deploy-bot:10.8.0.43_cuda12.2 .

# TRT 10.13.3.9 (Ada Lovelace / Blackwell)
docker build -f Dockerfile_10.13.3.9 -t trt-deploy-bot:10.13.3.9_cuda12.8 .
```

> Note: the resulting image is large (~21 GB) and there is room for slimming it down.

## Usage

### Run with docker-compose

```bash
# Put ONNX models in ./models, collect results from ./output
mkdir -p models output
docker compose run --rm trt_burner
```

This drops you into a shell inside the container where you run `trtexec`.

### Convert ONNX → TRT engine

```bash
# inside the container
trtexec \
  --onnx=/app/models/model.onnx \
  --saveEngine=/app/output/model.engine \
  --fp16
```

For dynamic-shape models, also pass `--minShapes` / `--optShapes` / `--maxShapes`.

### Inspect ONNX input shapes

```bash
python3 get_shape.py /app/models/model.onnx
# input: images shape: [1, 3, 640, 640]
```

Unknown (dynamic) dimensions are printed as `?`.

## CI/CD

The `create-release` custom pipeline in `bitbucket-pipelines.yml` registers a built Harbor
image as a release in our internal **ops-bot**. It takes the following variables:

| Variable | Description |
|----------|-------------|
| `VERSION` | Release version (ops-bot tag value) |
| `IMAGE_TAG` | Harbor image tag (e.g. `10.8.0.43_cuda.12.2.0_ubuntu22.04`) |

Because the TensorRT binaries cannot be fetched in CI, the **image build and push are done
manually on the host**, and the pipeline only handles release registration in ops-bot.

## References (internal Notion)

- [onnx → trt](https://www.notion.so/aivco/onnx-trt-1c925c7824ed801ea102fcadb4721238?source=copy_link)
- [TRT](https://www.notion.so/aivco/TRT-26a25c7824ed80fab8a0e18c1d0edc84?source=copy_link)
- [Additional notes](https://www.notion.so/aivco/26c25c7824ed8008b6f7df4d85beff24?source=copy_link)

## License

Internal-use repository.
