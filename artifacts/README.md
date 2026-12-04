# Hermes offline / local Kubernetes artifacts

Vendored materials to install [Hermes Agent](https://github.com/NousResearch/hermes-agent) on a local or air-gapped test cluster using the community Helm chart.

## Layout

| Path | Contents |
|------|----------|
| `charts/hermes-agent-1.30.0.tgz` | Packaged Helm chart (OCI source: `ghcr.io/jyje/hermes-agent-helm/hermes-agent:1.30.0`) |
| `charts/hermes-agent/` | Unpacked chart (no chart dependencies) |
| `images/hermes-agent-v0.23.6-amd64.tar.zst` | Hermes Agent image archive (zstd-compressed docker-load tar) |
| `images/busybox-1.38-amd64.tar` | Optional busybox image used by some chart init paths |
| `images/image-list.txt` | Pinned image refs + digests + archive names |
| `images/SHA256SUMS` | Checksums for the image archives |
| `images/SOURCE.txt` | Upstream provenance |
| `scripts/package-images.sh` | Re-pull / refresh image archives |
| `scripts/load-images.sh` | Load archives into docker / nerdctl / podman / kind |

Image archives under `images/` are stored with Git LFS.

## Install (local / offline test)

```bash
# 0) After clone, fetch LFS objects if needed
git lfs pull

# 1) Load images into the cluster runtime (archives are already under artifacts/images/)
./artifacts/scripts/load-images.sh
# or: IMAGE_LOADER=kind KIND_CLUSTER=kind ./artifacts/scripts/load-images.sh

# 2) Install Hermes with the test values override
helm upgrade --install hermes ./artifacts/charts/hermes-agent \
  --namespace hermes --create-namespace \
  -f helm-deploy/hermes-values.yaml \
  --wait

# 3) Optional chart smoke test
helm test hermes -n hermes
```

To refresh the image archives from upstream registries:

```bash
./artifacts/scripts/package-images.sh
```

Replace `env.OPENAI_API_KEY` in `helm-deploy/hermes-values.yaml` (or pass `--set-string env.OPENAI_API_KEY=...`) before expecting a live model round-trip.

For fully offline clusters after images are loaded, set `image.pullPolicy: Never` in the values file.
