#!/usr/bin/env bash
# Load offline image archives from artifacts/images/ into docker, nerdctl, podman, or kind.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
IMGDIR="${ROOT}/artifacts/images"
LIST="${ROOT}/artifacts/images/image-list.txt"
LOADER="${IMAGE_LOADER:-auto}" # auto|docker|nerdctl|podman|kind
KIND_CLUSTER="${KIND_CLUSTER:-kind}"

usage() {
  cat <<'EOF'
Usage: load-images.sh

Environment:
  IMAGE_LOADER   auto (default), docker, nerdctl, podman, or kind
  KIND_CLUSTER   kind cluster name when IMAGE_LOADER=kind (default: kind)

Expects archives listed in artifacts/images/image-list.txt
(.tar or .tar.zst) to already be present under artifacts/images/.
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

stream_archive() {
  local archive="$1"
  case "${archive}" in
    *.tar.zst)
      if ! command -v zstd >/dev/null 2>&1; then
        echo "error: zstd is required to read ${archive}" >&2
        exit 1
      fi
      zstd -d -c "${archive}"
      ;;
    *.tar)
      cat "${archive}"
      ;;
    *)
      echo "error: unsupported archive ${archive}" >&2
      exit 1
      ;;
  esac
}

load_stream() {
  case "${LOADER}" in
    docker) docker load ;;
    nerdctl) nerdctl load ;;
    podman) podman load ;;
    kind)
      # kind load image-archive expects a file path; materialize a temp tar.
      local tmp
      tmp="$(mktemp)"
      cat > "${tmp}"
      kind load image-archive --name "${KIND_CLUSTER}" "${tmp}"
      rm -f "${tmp}"
      ;;
  esac
}

LOADER="$(pick_loader)"
echo "Using loader: ${LOADER}"

while IFS= read -r line || [[ -n "${line}" ]]; do
  [[ -z "${line}" || "${line}" =~ ^# ]] && continue
  IFS='|' read -r ref _index _platform_digest archive <<<"${line}"
  archive_path="${IMGDIR}/${archive}"
  if [[ ! -f "${archive_path}" ]]; then
    echo "error: missing ${archive_path}; run package-images.sh or restore from git" >&2
    exit 1
  fi
  echo "Loading ${ref} from ${archive_path}"
  stream_archive "${archive_path}" | load_stream
done < "${LIST}"

echo "Images loaded. Install with helm using helm-deploy/hermes-values.yaml"
