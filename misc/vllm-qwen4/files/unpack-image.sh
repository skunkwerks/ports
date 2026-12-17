#!/bin/sh
# unpack-image.sh ROOT - unpack the image's layers from IMAGE_DIR into ROOT,
# lowest first, the way a container runtime would: a layer's whiteouts
# (.wh.NAME removes NAME, .wh..wh..opq empties its directory) are applied
# before its files.  Unpacked as the build user: owners are not kept and
# device nodes are skipped.
#
# Environment from the port: IMAGE_DIR, IMAGE_MANIFEST, IMAGE_BLOBS.

set -eu

die() {
	echo "unpack-image: $*" >&2
	exit 1
}

R=$1
M=$IMAGE_DIR/manifest_sha256_$IMAGE_MANIFEST.json

# The manifest lists the config, then the layers in order: the port must
# say the same.
want=$(printf '%s\n' $IMAGE_BLOBS)
got=$(grep -o '"sha256:[0-9a-f]\{64\}"' "$M" | tr -d '"' | sed 's/^sha256://')
[ "$want" = "$got" ] || die "the layers in $M are not IMAGE_BLOBS"

mkdir -p "$R"
for b in ${IMAGE_BLOBS#* }; do
	f=$IMAGE_DIR/sha256_$b
	tar -tf "$f" | grep -E '(^|/)\.wh\.' | while read -r w; do
		case /$w/ in
		*/../*) die "whiteout outside the root in $b: $w" ;;
		esac
		dir=$(dirname "$w")
		base=$(basename "$w")
		if [ "$base" = .wh..wh..opq ]; then
			[ ! -d "$R/$dir" ] || find "$R/$dir" -mindepth 1 -delete
		else
			rm -rf "$R/$dir/${base#.wh.}"
		fi
	done
	tar -xf "$f" -C "$R" --no-same-owner --no-xattrs --no-acls --no-fflags \
	    --exclude '.wh.*' \
	    --exclude 'dev/*' --exclude './dev/*'
	# later layers must be able to replace what is in these directories
	find "$R" -type d ! -perm -u+wx -exec chmod u+wx {} +
	echo "unpacked $b"
done
