#!/bin/bash
# VELIQEN OS changes over LineageOS 24 (lineage-24.0), 2026-12-24 (26-12-24B).
#
# Usage: ./apply.sh /path/to/lineage-24.0/tree
#
# Exact base tree for these patches:
#   manifests/lineage-24.0-base-pinned.xml  every project pinned to the commit the patches were taken from
#   manifests/veliqen-extra-repos.xml       treble_app, vendor/gapps, prebuilts/vndk/v30 (copy to .repo/local_manifests/)
#   manifests/treble-port.xml, treble-deps.xml  the local manifests VELIQEN adds to LineageOS (branch form)
#
# Steps:
#  1) applies per-project patches (git apply --3way)
#  2) unpacks extra-files.tar (dirs outside git, gitignored files)
#  3) recreates empty directories git cannot store
#  4) checks signing keys (not included)
#
# free-software/ holds VELIQEN's changes to the GPL/AGPL apps built in (BCR, Hypatia antivirus);
# the same files are inside extra-files.tar.
T=${1:?usage: $0 /path/to/lineage-24.0/tree}
D=$(cd "$(dirname "$0")" && pwd)

missing=0
for f in extra-files.tar patches/packages_apps_Launcher3.patch; do
  if [ ! -s "$D/$f" ]; then
    echo "!! $f is missing (over GitHub's 100 MB limit, it is not in this repository)."
    echo "   Put it at: $D/$f"
    missing=1
  fi
done
[ "$missing" = 0 ] || exit 1

ok=0; fail=0; skip=0
while IFS=$'\t' read -r p b f i d patch; do
  if [ ! -d "$T/$p" ]; then echo "SKIP (no project) $p"; skip=$((skip+1)); continue; fi
  if git -C "$T/$p" apply --3way --whitespace=nowarn "$D/$patch"; then
    echo "OK   $p"; ok=$((ok+1))
  else
    echo "FAIL $p"; fail=$((fail+1))
  fi
done < <(tail -n +2 "$D/SUMMARY.tsv")

tar -xf "$D/extra-files.tar" -C "$T" && echo "OK   extra-files.tar"
while read -r d; do mkdir -p "$T/$d"; done < "$D/empty-dirs.list" && echo "OK   empty dirs"

echo
echo "patches: $ok ok, $fail failed, $skip skipped"

if [ ! -f "$T/vendor/aizner/release-keys/releasekey.pk8" ]; then
  cat <<'MSG'

!! vendor/aizner/release-keys/ is missing (signing keys are NOT in this archive).
   Copy your own keys there, or create new ones (builds will not be OTA-compatible with old ones):
     mkdir -p vendor/aizner/release-keys && cd vendor/aizner/release-keys
     for k in releasekey platform shared media networkstack nfc bluetooth sdk_sandbox verifiedboot; do
       ../../../development/tools/make_key $k '/CN=VELIQEN/'; done
MSG
fi
[ "$fail" = 0 ]
