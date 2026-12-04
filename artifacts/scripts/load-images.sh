#!/usr/bin/env bash
# Load offline image tarballs into docker, nerdctl, or a kind cluster node.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARDIR="${ROOT}/artifacts/images/tarballs"
LIST="${ROOT}/artifacts/images/image-list.txt"
LOADER="${IMAGE_LOADER:-auto}" # auto|docker|nerdctl|podman|kind
KIND_CLUSTER="${KIND_CLUSTER:-kind}"

usage() {
  cat <<'EOF'
Usage: load-images.sh

Environment:
  IMAGE_LOADER   auto (default), docker, nerdctl, podman, or kind
  KIND_CLUSTER   kind cluster name when IMAGE_LOADER=kind (default: kind)

Expects tarballs from package-images.sh under artifacts/images/tarballs/.
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

if [[ ! -d "${TARDIR}" ]]; then
  echo "error: missing ${TARDIR}; run artifacts/scripts/package-images.sh first" >&2
  exit 1
fi

pick_loader() {
  case "${LOADER}" in
    auto)
      if command -v docker >/dev/null 2>&1; then echo docker
      elif command -v nerdctl >/dev/null 2>&1; then echo nerdctl
      elif command -v podman >/dev/null 2>&1; then echo podman
      elif command -v kind >/dev/null 2>&1; then echo kind
      else
        echo "error: no docker/nerdctl/podman/kind found" >&2
        exit 1
      fi
      ;;
    docker|nerdctl|podman|kind) echo "${LOADER}" ;;
    *)
      echo "error: unknown IMAGE_LOADER=${LOADER}" >&2
      exit 1
      ;;
  esac
}

LOADER="$(pick_loader)"
echo "Using loader: ${LOADER}"

while IFS= read -r line || [[ -n "${line}" ]]; do
  [[ -z "${line}" || "${line}" =~ ^# ]] && continue
  IFS='|' read -r ref _index _platform_digest archive <<<"${line}"
  tarfile="${TARDIR}/${archive}"
  if [[ ! -f "${tarfile}" ]]; then
    echo "error: missing ${tarfile}; run package-images.sh first" >&2
    exit 1
  fi
  echo "Loading ${ref} from ${tarfile}"
  case "${LOADER}" in
    docker) docker load -i "${tarfile}" ;;
    nerdctl) nerdctl load -i "${tarfile}" ;;
    podman) podman load -i "${tarfile}" ;;
    kind) kind load image-archive --name "${KIND_CLUSTER}" "${tarfile}" ;;
  esac
done < "${LIST}"

echo "Images loaded. Install with helm using helm-deploy/hermes-values.yaml"
