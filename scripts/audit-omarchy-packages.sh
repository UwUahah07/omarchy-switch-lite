#!/usr/bin/env bash
set -euo pipefail

readonly OMARCHY_REF="${OMARCHY_REF:-quattro}"
readonly RAW_BASE_URL="https://raw.githubusercontent.com/omacom/omarchy/${OMARCHY_REF}/install"

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

for command in curl pacman awk sort comm; do
  command -v "$command" >/dev/null 2>&1 || die "required command not found: $command"
done
[[ "$OMARCHY_REF" =~ ^[A-Za-z0-9._/-]+$ && "$OMARCHY_REF" != *..* ]] ||
  die "OMARCHY_REF must be a branch or tag name"

tmp_dir=$(mktemp -d)
cleanup() {
  rm -rf -- "$tmp_dir"
}
trap cleanup EXIT

base_manifest="${tmp_dir}/omarchy-base.packages"
aarch64_manifest="${tmp_dir}/omarchy-aarch64.packages"
printf 'Fetching Omarchy package manifests from ref %s...\n' "$OMARCHY_REF"
curl --fail --location --proto '=https' --tlsv1.2 \
  --output "$base_manifest" "${RAW_BASE_URL}/omarchy-base.packages" ||
  die "could not fetch Omarchy base package manifest"
curl --fail --location --proto '=https' --tlsv1.2 \
  --output "$aarch64_manifest" "${RAW_BASE_URL}/omarchy-aarch64.packages" ||
  die "could not fetch Omarchy AArch64 package manifest"

awk '
  /^[[:space:]]*#/ || /^[[:space:]]*$/ { next }
  { print $1 }
' "$base_manifest" "$aarch64_manifest" | LC_ALL=C sort -u >"${tmp_dir}/requested.txt"

pacman -Sl 2>/dev/null | awk '{ print $2 }' | LC_ALL=C sort -u >"${tmp_dir}/available.txt" ||
  die "could not read configured pacman repositories"

comm -12 "${tmp_dir}/requested.txt" "${tmp_dir}/available.txt" >"${tmp_dir}/present.txt"
comm -23 "${tmp_dir}/requested.txt" "${tmp_dir}/available.txt" >"${tmp_dir}/unresolved.txt"

printf 'Omarchy ref: %s\n' "$OMARCHY_REF"
printf 'Packages in generic base + AArch64 manifests: %s\n' \
  "$(wc -l <"${tmp_dir}/requested.txt" | tr -d ' ')"
printf 'Found in configured pacman repositories: %s\n' \
  "$(wc -l <"${tmp_dir}/present.txt" | tr -d ' ')"
printf 'Not found in configured pacman repositories: %s\n\n' \
  "$(wc -l <"${tmp_dir}/unresolved.txt" | tr -d ' ')"

if [[ -s "${tmp_dir}/unresolved.txt" ]]; then
  cat "${tmp_dir}/unresolved.txt"
fi

printf '\nThis is not an install list or compatibility verdict. Unresolved packages may be in Omarchy repos or the AUR.\n'
