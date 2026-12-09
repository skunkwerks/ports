#!/bin/sh
# An OCI hook for podman on FreeBSD: apply the plugin's rctl.* annotations
# to the container's jail, DESIGN.md section 8.3. ocijail names the jail
# after the container id. rctl fails harmlessly where it is refused.
set -o pipefail
export PATH=/usr/local/bin:$PATH
INPUT=$(cat -)
ID=$(echo "$INPUT" | jq -er .id)
STATUS=$(echo "$INPUT" | jq -er .status)

if [ "$STATUS" = "created" ]; then
  echo "$INPUT" | jq -r '.annotations // {} | to_entries[]
    | select(.key | startswith("rctl."))
    | [.key[5:], .value] | @tsv' \
  | while IFS="$(printf '\t')" read -r resource value; do
      rctl -a "jail:${ID}:${resource}:deny=${value}" || true
    done
fi

if [ "$STATUS" = "stopped" ]; then
  rctl -r "jail:${ID}" || true
fi

exit 0
