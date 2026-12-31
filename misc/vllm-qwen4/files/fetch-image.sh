#!/bin/sh
# fetch-image.sh auto|curl - put the pinned image into IMAGE_DIR: the
# manifest as manifest_sha256_<hex>.json, every blob as sha256_<hex>.
# Files already there are kept; distinfo checks them afterwards.
#
#   auto	skopeo if installed (it reads the podman/skopeo login, see
#		"podman login docker.io"), otherwise curl
#   curl	curl; a Docker Hub login from DOCKERHUB_USER and
#		DOCKERHUB_TOKEN if both are set, otherwise anonymous
#
# Environment from the port: IMAGE_REPO, IMAGE_DIR, IMAGE_MANIFEST,
# IMAGE_BLOBS (config first, then the layers).

set -eu

die() {
	echo "fetch-image: $*" >&2
	exit 1
}

check() { # file sha256
	[ "$(sha256 -q "$1")" = "$2" ]
}

cd "$IMAGE_DIR"
M=manifest_sha256_$IMAGE_MANIFEST.json

missing=
[ -f "$M" ] || missing=manifest
for b in $IMAGE_BLOBS; do
	[ -f "sha256_$b" ] || missing="$missing $b"
done
[ -n "$missing" ] || exit 0

if [ "$1" = auto ] && command -v skopeo > /dev/null; then
	t=$(mktemp -d "$IMAGE_DIR/.skopeo.XXXXXX")
	trap 'rm -rf "$t"' EXIT
	skopeo copy --preserve-digests \
	    "docker://docker.io/$IMAGE_REPO@sha256:$IMAGE_MANIFEST" "dir:$t"
	check "$t/manifest.json" "$IMAGE_MANIFEST" ||
	    die "skopeo wrote a manifest that is not sha256:$IMAGE_MANIFEST"
	# dir: names each blob by its hex digest
	for b in $IMAGE_BLOBS; do
		check "$t/$b" "$b" || die "sha256 mismatch for blob $b"
		mv "$t/$b" "sha256_$b"
	done
	mv "$t/manifest.json" "$M"
	exit 0
fi

command -v curl > /dev/null || die "needs curl (or skopeo)"
REG=https://registry-1.docker.io/v2/$IMAGE_REPO
AUTH="https://auth.docker.io/token?service=registry.docker.io&scope=repository:$IMAGE_REPO:pull"

# A token lasts a few minutes: take a new one for every file.
token() {
	if [ -n "${DOCKERHUB_USER:-}" ] && [ -n "${DOCKERHUB_TOKEN:-}" ]; then
		# from stdin, so the secret is not in the process list
		printf 'user = "%s:%s"\n' "$DOCKERHUB_USER" "$DOCKERHUB_TOKEN" |
		    curl -s -m 30 -K - "$AUTH"
	else
		curl -s -m 30 "$AUTH"
	fi | sed -n 's/.*"token": *"\([^"]*\)".*/\1/p'
}

get() { # path file sha256 [header]
	T=$(token)
	[ -n "$T" ] || die "no token from auth.docker.io"
	curl -fSL --retry 5 -C - -H "Authorization: Bearer $T" \
	    ${4:+-H "$4"} "$REG/$1" -o "$2.part" || :
	if ! check "$2.part" "$3"; then
		rm -f "$2.part"
		die "download of $2 failed or its sha256 is wrong"
	fi
	mv "$2.part" "$2"
}

[ -f "$M" ] || get "manifests/sha256:$IMAGE_MANIFEST" "$M" "$IMAGE_MANIFEST" \
    'Accept: application/vnd.docker.distribution.manifest.v2+json, application/vnd.oci.image.manifest.v1+json'
for b in $IMAGE_BLOBS; do
	[ -f "sha256_$b" ] || get "blobs/sha256:$b" "sha256_$b" "$b"
done
