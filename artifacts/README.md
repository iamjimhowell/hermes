# Hermes offline / local Kubernetes artifacts

Vendored materials to install [Hermes Agent](https://github.com/NousResearch/hermes-agent) on a local or air-gapped test cluster using the community Helm chart.

## Layout

| Path | Contents |
|------|----------|
| `charts/hermes-agent-1.30.0.tgz` | Packaged Helm chart (OCI source: `ghcr.io/jyje/hermes-agent-helm/hermes-agent:1.30.0`) |
| `charts/hermes-agent/` | Unpacked chart (no chart dependencies) |
| `images/image-list.txt` | Pinned image refs + digests |
| `images/SOURCE.txt` | Upstream provenance |
| `images/tarballs/` | Docker-loadable archives (generated; not committed) |
| `scripts/package-images.sh` | Pull + save image tarballs |
| `scripts/load-images.sh` | Load tarballs into docker / nerdctl / podman / kind |

## Install (local / offline test)

```bash
# 1) Build offline image archives (once; requires network + crane)
./artifacts/scripts/package-images.sh

# 2) Load images into the cluster runtime
./artifacts/scripts/load-images.sh
# or: IMAGE_LOADER=kind KIND_CLUSTER=kind ./artifacts/scripts/load-images.sh

# 3) Install Hermes with the test values override
helm upgrade --install hermes ./artifacts/charts/hermes-agent \
  --namespace hermes --create-namespace \
  -f helm-deploy/hermes-values.yaml \
  --wait

# 4) Optional chart smoke test
helm test hermes -n hermes
```

Replace `env.OPENAI_API_KEY` in `helm-deploy/hermes-values.yaml` (or pass `--set-string env.OPENAI_API_KEY=...`) before expecting a live model round-trip.

For fully offline clusters after images are loaded, set `image.pullPolicy: Never` in the values file.
