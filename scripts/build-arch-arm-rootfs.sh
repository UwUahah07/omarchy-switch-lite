#!/usr/bin/env bash
set -euo pipefail

readonly ARCH_ROOTFS_URL="https://os.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz"
readonly ARCH_ROOTFS_SIG_URL="${ARCH_ROOTFS_URL}.sig"
readonly ARCH_LINUX_ARM_SIGNING_KEY="68B3537F39A313B3E574D06777193F152BDBE6A6"

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

usage() {
  printf 'Usage: %s NEW_ROOTFS_DIRECTORY\n' "${0##*/}" >&2
}

if [[ $# -ne 1 ]]; then
  usage
  exit 2
fi

for command in curl gpg bsdtar; do
  command -v "$command" >/dev/null 2>&1 || die "required command not found: $command"
done

[[ $(id -u) -eq 0 ]] || die "run as root so bsdtar can preserve file ownership"

output_arg=$1
output_name=$(basename -- "$output_arg")
[[ "$output_name" != "/" && "$output_name" != "." ]] || die "invalid output directory"

output_parent=$(dirname -- "$output_arg")
mkdir -p -- "$output_parent"
output_parent=$(cd -- "$output_parent" && pwd -P)
output_dir="${output_parent}/${output_name}"

[[ ! -e "$output_dir" && ! -L "$output_dir" ]] || die "output path already exists: $output_dir"

tmp_dir=$(mktemp -d "${output_parent}/.omarchy-switch-lite.XXXXXX")
cleanup() {
  rm -rf -- "$tmp_dir"
}
trap cleanup EXIT

archive="${tmp_dir}/ArchLinuxARM-aarch64-latest.tar.gz"
signature="${archive}.sig"
gnupg_home="${tmp_dir}/gnupg"
rootfs="${tmp_dir}/rootfs"
mkdir -m 700 -- "$gnupg_home"
mkdir -- "$rootfs"

printf 'Downloading generic Arch Linux ARM AArch64 rootfs...\n'
curl --fail --location --proto '=https' --tlsv1.2 --output "$archive" "$ARCH_ROOTFS_URL"
curl --fail --location --proto '=https' --tlsv1.2 --output "$signature" "$ARCH_ROOTFS_SIG_URL"

printf 'Importing the pinned Arch Linux ARM signing key and verifying archive...\n'
gpg --batch --homedir "$gnupg_home" --keyserver hkps://keys.openpgp.org \
  --recv-keys "$ARCH_LINUX_ARM_SIGNING_KEY"
gpg --batch --homedir "$gnupg_home" --verify "$signature" "$archive"

printf 'Extracting rootfs to a temporary directory...\n'
bsdtar --acls --xattrs --numeric-owner -xpf "$archive" -C "$rootfs"
[[ -f "${rootfs}/etc/os-release" && -x "${rootfs}/usr/bin/pacman" ]] ||
  die "downloaded archive does not look like an Arch Linux ARM rootfs"

mv -- "$rootfs" "$output_dir"
printf 'Rootfs created at: %s\n' "$output_dir"
printf 'This is userspace only; do not boot its generic kernel on a Switch.\n'
