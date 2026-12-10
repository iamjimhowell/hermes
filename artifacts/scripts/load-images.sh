#!/usr/bin/env bash
# Load offline image .tar archives from artifacts/images/ into docker, nerdctl, podman, or kind.
# Real docker-save archives must replace the committed placeholders first.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
IMGDIR="${ROOT}/artifacts/images"
LIST="${ROOT}/artifacts/images/image-list.txt"
LOADER="${IMAGE_LOADER:-auto}" # auto|docker|nerdctl|podman|kind
KIND_CLUSTER="${KIND_CLUSTER:-kind}"
# Placeholders are tiny text stubs; real docker-save tars are much larger.
MIN_REAL_BYTES="${MIN_REAL_IMAGE_BYTES:-1048576}"

usage() {
  cat <<'EOF'
Usage: load-images.sh

Environment:
  IMAGE_LOADER   auto (default), docker, nerdctl, podman, or kind
  KIND_CLUSTER   kind cluster name when IMAGE_LOADER=kind (default: kind)

Expects real .tar archives (not git placeholders) listed in
artifacts/images/image-list.txt under artifacts/images/.
Produce them with package-images.sh or docker save — see artifacts/images/README.md.
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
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

is_placeholder() {
  local path="$1"
  local size
  size="$(wc -c < "${path}" | tr -d ' ')"
  if [[ "${size}" -lt "${MIN_REAL_BYTES}" ]]; then
    return 0
  fi
  if head -c 12 "${path}" 2>/dev/null | grep -q 'PLACEHOLDER'; then
    return 0
  fi
  return 1
}

LOADER="$(pick_loader)"
echo "Using loader: ${LOADER}"

while IFS= read -r line || [[ -n "${line}" ]]; do
  [[ -z "${line}" || "${line}" =~ ^# ]] && continue
  IFS='|' read -r ref _index _platform_digest archive <<<"${line}"
  archive_path="${IMGDIR}/${archive}"
  if [[ ! -f "${archive_path}" ]]; then
    echo "error: missing ${archive_path}" >&2
    echo "Supply a real docker-save tar (see artifacts/images/README.md)." >&2
    exit 1
  fi
  if is_placeholder "${archive_path}"; then
    echo "error: ${archive_path} is still a placeholder, not a real image archive." >&2
    echo "Replace it locally, e.g.:" >&2
    echo "  ./artifacts/scripts/package-images.sh" >&2
    echo "  # or: docker save -o ${archive_path} <image>" >&2
    echo "See artifacts/images/README.md." >&2
    exit 1
  fi
  echo "Loading ${ref} from ${archive_path}"
  case "${LOADER}" in
    docker) docker load -i "${archive_path}" ;;
    nerdctl) nerdctl load -i "${archive_path}" ;;
    podman) podman load -i "${archive_path}" ;;
    kind) kind load image-archive --name "${KIND_CLUSTER}" "${archive_path}" ;;
  esac
done < "${LIST}"

echo "Images loaded. Install with helm using helm-deploy/hermes-values.yaml"
