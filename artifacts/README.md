# Hermes offline / local Kubernetes artifacts

Vendored materials to install [Hermes Agent](https://github.com/NousResearch/hermes-agent) on a local or air-gapped test cluster using the community Helm chart.

## Layout

| Path | Contents |
|------|----------|
| `charts/hermes-agent-1.30.0.tgz` | Packaged Helm chart (OCI source: `ghcr.io/jyje/hermes-agent-helm/hermes-agent:1.30.0`) |
| `charts/hermes-agent/` | Unpacked chart (no chart dependencies) |
| `images/*.tar` | **Placeholders only** — replace locally with real docker-save archives |
| `images/README.md` | How to supply real image tars |
| `images/image-list.txt` | Pinned image refs + digests + archive names |
| `images/SOURCE.txt` | Upstream provenance |
| `scripts/package-images.sh` | Pull / write real image archives locally (do not commit) |
| `scripts/load-images.sh` | Load real archives into docker / nerdctl / podman / kind |

Real container images are **not** stored in this repository. Use images you already pulled, or run `package-images.sh`.

## Install (local / offline test)

```bash
# 1) Put real docker-save .tar files under artifacts/images/
#    (if images are already local)
docker save -o artifacts/images/hermes-agent-v0.23.6-amd64.tar nousresearch/hermes-agent:v0.23.6
docker save -o artifacts/images/busybox-1.38-amd64.tar busybox:1.38
#    or: ./artifacts/scripts/package-images.sh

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
