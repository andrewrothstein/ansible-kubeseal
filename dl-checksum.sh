#!/usr/bin/env sh
set -eu
MIRROR=https://github.com/bitnami-labs/sealed-secrets/releases/download

# https://github.com/bitnami-labs/sealed-secrets/releases/download/v0.17.3/sealed-secrets_0.17.3_checksums.txt
# https://github.com/bitnami-labs/sealed-secrets/releases/download/v0.17.3/kubeseal-0.17.3-linux-amd64.tar.gz

DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT

dl()
{
    local ver="$1"
    local lchecksums="$2"
    local os="$3"
    local arch="$4"
    local archive_type="${5:-tar.gz}"
    local platform="${os}-${arch}"
    local file="kubeseal-${ver}-${platform}.${archive_type}"
    local url="${MIRROR}/v${ver}/${file}"
    local sum
    # exact filename match: "<hash>  <file>"
    sum=$(awk -v f="$file" '$2 == f || $2 == "*" f {print $1}' "$lchecksums")
    if ! printf '%s' "$sum" | grep -Eqx '[0-9a-f]{64}'; then
        echo "ERROR: no valid sha256 for ${file} in ${lchecksums##*/} (got '${sum}')" >&2
        exit 1
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver() {
    local ver="$1"
    local lchecksums="${DIR}/sealed-secrets_${ver}_checksums.txt"
    curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksums" \
         "${MIRROR}/v${ver}/sealed-secrets_${ver}_checksums.txt"
    printf "  '%s':\n" "$ver"
    dl "$ver" "$lchecksums" darwin amd64
    dl "$ver" "$lchecksums" darwin arm64
    dl "$ver" "$lchecksums" linux amd64
    dl "$ver" "$lchecksums" linux arm
    dl "$ver" "$lchecksums" linux arm64
    dl "$ver" "$lchecksums" windows amd64
}

for v in "${@:-0.41.2}"; do
    dl_ver "$v"
done
