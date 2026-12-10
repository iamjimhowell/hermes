# Image archives (local supply)

Do **not** commit real container image archives to this repository.

Place real docker-loadable `.tar` files here (same filenames as the stubs):

| File | Source image |
|------|----------------|
| `hermes-agent-v0.23.6-amd64.tar` | `docker.io/nousresearch/hermes-agent:v0.23.6` (linux/amd64) |
| `busybox-1.38-amd64.tar` | `docker.io/library/busybox:1.38` (linux/amd64) |

The committed files with those names are **placeholders only**. Replace them locally before install.

## Produce the tars

If you already have the images pulled:

```bash
docker save -o artifacts/images/hermes-agent-v0.23.6-amd64.tar nousresearch/hermes-agent:v0.23.6
docker save -o artifacts/images/busybox-1.38-amd64.tar busybox:1.38
```

Or refresh from registries with crane:

```bash
./artifacts/scripts/package-images.sh
```

Then load into the cluster runtime:

```bash
./artifacts/scripts/load-images.sh
```

Pinned digests and provenance: `image-list.txt`, `SOURCE.txt`.
