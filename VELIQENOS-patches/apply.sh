#!/bin/bash
# Usage: ./apply.sh /path/to/lineage-24.0/tree
# 1) applies per-project patches (git apply --3way)
# 2) unpacks extra-files.tar (dirs outside git, gitignored files)
# 3) recreates empty directories git cannot store
# 4) checks signing keys (not included in this archive)
T=${1:?tree path}; D=$(cd "$(dirname "$0")" && pwd); fail=0
tail -n +2 "$D/SUMMARY.tsv" | while IFS=$'\t' read -r p b f i d patch; do
  [ -d "$T/$p" ] || { echo "SKIP (no project) $p"; continue; }
  if git -C "$T/$p" apply --3way --whitespace=nowarn "$D/$patch"; then echo "OK   $p"; else echo "FAIL $p"; fi
done
tar -xf "$D/extra-files.tar" -C "$T" && echo "OK   extra-files.tar"
while read -r d; do mkdir -p "$T/$d"; done < "$D/empty-dirs.list" && echo "OK   empty dirs"
if [ ! -f "$T/vendor/aizner/release-keys/releasekey.pk8" ]; then
  cat <<'MSG'

!! vendor/aizner/release-keys/ is missing (signing keys are NOT in this archive).
   Copy your own keys there, or create new ones (builds will not be OTA-compatible with old ones):
     mkdir -p vendor/aizner/release-keys && cd vendor/aizner/release-keys
     for k in releasekey platform shared media networkstack nfc bluetooth sdk_sandbox verifiedboot; do
       ../../../development/tools/make_key $k '/CN=VELIQEN/'; done
MSG
fi
