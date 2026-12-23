#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
INSTALLER="${ROOT}/install.sh"
[[ -f "${INSTALLER}" ]] || { echo "install.sh is missing" >&2; exit 1; }

export INSTALLER_SOURCE_ONLY=1
# shellcheck disable=SC1090
source "${INSTALLER}"

_arg_install_container_runtime=auto
_arg_update_firmware=force
_arg_python_choice=new-venv
_arg_reboot_option=ask
_arg_mode_container=on
_arg_install_kmd=on
_arg_install_hugepages=on
_arg_install_sfpi=on
normalize_options
[[ "${_arg_install_container_runtime}" = none ]]
[[ "${_arg_install_kmd}" = off ]]
[[ "${_arg_install_hugepages}" = off ]]
[[ "${_arg_install_sfpi}" = off ]]
[[ "${_arg_reboot_option}" = never ]]

_arg_install_container_runtime=none
_arg_mode_container=off
_arg_install_kmd=on
_arg_install_hugepages=on
_arg_install_sfpi=on
normalize_options
# These globals are consumed by functions sourced from the generated script.
# shellcheck disable=SC2034
DISTRO_ID=ubuntu
# shellcheck disable=SC2034
PKG_MANAGER=apt-get
resolve_base_packages
[[ "${BASE_SYSTEM_PACKAGES[*]}" = *"cargo rustc"* ]]

_arg_kmd_version=1.2.3
_arg_systools_version=2.3.4
_arg_sfpi_version=""
_arg_smi_version=3.4.5
_arg_flash_version=""
# shellcheck disable=SC2034
TTIS_IMPORTED_PACKAGES=("extra-system|on|4.5.6|system" "extra-python|on|5.6.7|python")
build_package_registry
resolve_package_actions
[[ "${SYSTEM_PACKAGES[*]}" = *"tenstorrent-dkms=1.2.3"* ]]
[[ "${SYSTEM_PACKAGES[*]}" = *"extra-system=4.5.6"* ]]
[[ "${PYTHON_PACKAGES[*]}" = *"tt-smi==3.4.5"* ]]
[[ "${PYTHON_PACKAGES[*]}" = *"extra-python==5.6.7"* ]]

old_path="${PATH}"
# shellcheck disable=SC2123
PATH=/nonexistent
_arg_install_container_runtime=auto
resolve_container_runtime
PATH="${old_path}"
[[ "${RESOLVED_CONTAINER_RUNTIME}" = docker ]]
[[ "${CONTAINER_RUNTIME_PRESENT}" = 0 ]]

PKG_MANAGER=dnf
resolve_package_actions
[[ "${SYSTEM_PACKAGES[*]}" = *"tenstorrent-dkms-1.2.3"* ]]
# shellcheck disable=SC2034
PKG_MANAGER=apt-get

_arg_update_firmware=off
resolve_firmware_action
[[ "${RESOLVED_FIRMWARE_ACTION}" = skip ]]
_arg_update_firmware=on
resolve_firmware_action
[[ "${RESOLVED_FIRMWARE_ACTION}" = update ]]
_arg_update_firmware=force
resolve_firmware_action
[[ "${RESOLVED_FIRMWARE_ACTION}" = force-flash ]]

# --- normalize_options: backward-compat "no" and invalid values ---
_arg_install_container_runtime=no
_arg_mode_container=off
normalize_options
[[ "${_arg_install_container_runtime}" = none ]]

expect_fail() {
	echo "expected failure: $1"
	shift
	if "$@"; then
		echo "did not fail as expected: $*" >&2
		exit 1
	fi
}

_arg_install_container_runtime=invalid
expect_fail "invalid container runtime" normalize_options
_arg_install_container_runtime=auto

_arg_update_firmware=invalid
expect_fail "invalid firmware option" normalize_options
_arg_update_firmware=force

_arg_python_choice=conda
expect_fail "invalid Python strategy" normalize_options
_arg_python_choice=new-venv

_arg_reboot_option=maybe
expect_fail "invalid reboot option" normalize_options
_arg_reboot_option=ask

# --- resolve_base_packages: every distro branch ---
for d in ubuntu debian fedora rhel centos; do
	DISTRO_ID="${d}"
	resolve_base_packages
	[[ "${#BASE_SYSTEM_PACKAGES[@]}" -gt 0 ]]
	if [[ "${d}" = rhel || "${d}" = centos ]]; then
		[[ "${BASE_BOOTSTRAP_PACKAGES[*]}" = epel-release ]]
		[[ "${BASE_SYSTEM_PACKAGES[*]}" != *epel-release* ]]
	else
		[[ "${#BASE_BOOTSTRAP_PACKAGES[@]}" -eq 0 ]]
	fi
done
DISTRO_ID=arch
expect_fail "unsupported distribution" resolve_base_packages
DISTRO_ID=ubuntu
resolve_base_packages

# --- resolve_package_actions: bare names and off flags ---
_arg_install_kmd=off
_arg_systools_version=""
_arg_install_tt_smi=on
_arg_smi_version=""
_arg_install_tt_flash=off
_arg_install_sfpi=on
_arg_sfpi_version=""
# shellcheck disable=SC2034
TTIS_IMPORTED_PACKAGES=()
build_package_registry
resolve_package_actions
[[ "${SYSTEM_PACKAGES[*]}" = *"sfpi"* ]]
[[ "${SYSTEM_PACKAGES[*]}" != *"tenstorrent-dkms"* ]]
[[ "${PYTHON_PACKAGES[*]}" = *"tt-smi"* ]]
[[ "${PYTHON_PACKAGES[*]}" != *"tt-flash"* ]]
[[ "${SYSTEM_PACKAGES[*]}" = "$(printf '%s\n' "${SYSTEM_PACKAGES[@]}" | LC_ALL=C sort | paste -sd ' ' -)" ]]
[[ "${PYTHON_PACKAGES[*]}" = "$(printf '%s\n' "${PYTHON_PACKAGES[@]}" | LC_ALL=C sort | paste -sd ' ' -)" ]]

# --- resolve_container_runtime: stubbed environments ---
docker_bin=$(mktemp -d)
cat > "${docker_bin}/docker" <<'STUB'
#!/bin/bash
[[ "${1:-}" = "info" ]] && exit 1
exit 0
STUB
chmod +x "${docker_bin}/docker"
podman_bin=$(mktemp -d)
cat > "${podman_bin}/podman" <<'STUB'
#!/bin/bash
exit 0
STUB
chmod +x "${podman_bin}/podman"
podman_shim_bin=$(mktemp -d)
cat > "${podman_shim_bin}/docker" <<'STUB'
#!/bin/bash
printf '%s\n' 'podman version 5.0.0'
STUB
cat > "${podman_shim_bin}/podman" <<'STUB'
#!/bin/bash
exit 0
STUB
chmod +x "${podman_shim_bin}/docker" "${podman_shim_bin}/podman"
old_path="${PATH}"

PATH="${docker_bin}"
_arg_install_container_runtime=auto
resolve_container_runtime
[[ "${RESOLVED_CONTAINER_RUNTIME}" = docker ]]
[[ "${CONTAINER_RUNTIME_PRESENT}" = 1 ]]
[[ "${CONTAINER_PULL_PREFIX}" = sudo ]]
[[ "${CONTAINER_CLI}" = docker ]]

_arg_install_container_runtime=docker
resolve_container_runtime
[[ "${RESOLVED_CONTAINER_RUNTIME}" = docker ]]
[[ "${CONTAINER_RUNTIME_PRESENT}" = 1 ]]

_arg_install_container_runtime=none
resolve_container_runtime
[[ "${RESOLVED_CONTAINER_RUNTIME}" = none ]]
[[ "${CONTAINER_RUNTIME_PRESENT}" = 1 ]]
[[ "${CONTAINER_CLI}" = docker ]]
[[ "${CONTAINER_PULL_PREFIX}" = sudo ]]

PATH="${podman_bin}"
_arg_install_container_runtime=auto
resolve_container_runtime
[[ "${RESOLVED_CONTAINER_RUNTIME}" = podman ]]
[[ "${CONTAINER_RUNTIME_PRESENT}" = 1 ]]
[[ "${CONTAINER_CLI}" = podman ]]

PATH="${podman_shim_bin}"
_arg_install_container_runtime=auto
resolve_container_runtime
[[ "${RESOLVED_CONTAINER_RUNTIME}" = podman ]]
[[ "${CONTAINER_RUNTIME_PRESENT}" = 1 ]]
[[ "${CONTAINER_CLI}" = podman ]]

PATH="${old_path}"
rm -rf "${docker_bin}" "${podman_bin}" "${podman_shim_bin}"

_arg_install_container_runtime=auto
_arg_install_metalium_container=off
_arg_install_metalium_models_container=off
_arg_install_forge_container=off
disable_unused_container_runtime
[[ "${_arg_install_container_runtime}" = none ]]

# --- render_install_plan: deterministic preview ---
# shellcheck disable=SC2034
declare DISTRO_ID=ubuntu VERSION_ID=24.04 PKG_MANAGER=apt-get
# shellcheck disable=SC2034
declare -a BASE_SYSTEM_PACKAGES=(git jq)
# shellcheck disable=SC2034
declare -a BASE_BOOTSTRAP_PACKAGES=()
# shellcheck disable=SC2034
declare -a SYSTEM_PACKAGES=(sfpi=1.2.3)
# shellcheck disable=SC2034
declare -a PYTHON_PACKAGES=(tt-smi==1.2.3)
# shellcheck disable=SC2034
declare RESOLVED_FIRMWARE_ACTION=force-flash RESOLVED_CONTAINER_RUNTIME=docker CONTAINER_RUNTIME_PRESENT=1
# shellcheck disable=SC2034
declare CONTAINER_CLI=docker
# shellcheck disable=SC2034
declare _arg_fw_version=1.2.3 _arg_install_hugepages=on \
	_arg_metalium_image_url=ghcr.io/tenstorrent/tt-metal _arg_metalium_image_tag=latest \
	_arg_install_metalium_container=on _arg_install_metalium_models_container=off \
	_arg_forge_image_url=ghcr.io/tenstorrent/tt-xla _arg_forge_image_tag=latest \
	_arg_install_forge_container=off _arg_install_inference_server=on \
	_arg_install_studio=on _arg_python_choice=new-venv _arg_reboot_option=never \
	_arg_pull_container_images=on _arg_export_schema=
plan=$(TT_INSTALLER_ARCH=x86_64 TT_INSTALLER_KERNEL=6.0.0-test render_install_plan)
[[ "${plan}" == *"Platform: ubuntu 24.04 (apt-get)"* ]]
[[ "${plan}" == *"Architecture: x86_64"* ]]
[[ "${plan}" == *"Kernel: 6.0.0-test"* ]]
[[ "${plan}" == *"TT system packages: sfpi=1.2.3"* ]]
[[ "${plan}" == *"Python packages: tt-smi==1.2.3"* ]]
[[ "${plan}" == *"Firmware: force-flash 1.2.3"* ]]
[[ "${plan}" == *"Containers: runtime=docker present=1"* ]]
[[ "${plan}" == *"Metalium image:"*"(pull during install)"* ]]
[[ "${plan}" == *"Metalium Models image:"*"(disabled)"* ]]
[[ "${plan}" == *"Export: suppressed"* ]]

RESOLVED_CONTAINER_RUNTIME=none
CONTAINER_RUNTIME_PRESENT=0
CONTAINER_CLI=""
plan=$(TT_INSTALLER_ARCH=x86_64 TT_INSTALLER_KERNEL=6.0.0-test render_install_plan)
[[ "${plan}" == *"Metalium image: ghcr.io/tenstorrent/tt-metal:latest (disabled)"* ]]

# Package source: Cloudsmith tenstorrent/main, never the old ppa.tenstorrent.com.
cs_url="https://dl.cloudsmith.io/public/tenstorrent/main"
cs_key="${cs_url}/gpg.A10C91B6048E337B.key"
cs_deb="deb [signed-by=/etc/apt/keyrings/tenstorrent-main.asc] ${cs_url}/deb"
[[ "$(DISTRO_ID=ubuntu VERSION_CODENAME=noble tt_pkg_source)" = "${cs_deb}/ubuntu noble main" ]]
[[ "$(DISTRO_ID=ubuntu VERSION_CODENAME=jammy tt_pkg_source)" = "${cs_deb}/ubuntu jammy main" ]]
[[ "$(DISTRO_ID=debian VERSION_CODENAME=trixie tt_pkg_source)" = "${cs_deb}/debian trixie main" ]]
# Unknown codenames fall back to the newest known suite, with a warning on stderr.
[[ "$(DISTRO_ID=ubuntu VERSION_CODENAME=resolute tt_pkg_source 2>/dev/null)" = "${cs_deb}/ubuntu noble main" ]]
[[ "$(DISTRO_ID=ubuntu VERSION_CODENAME=resolute tt_pkg_source 2>&1 >/dev/null)" = *"no 'resolute' suite, using 'noble'"* ]]
[[ "$(DISTRO_ID=debian VERSION_CODENAME=forky tt_pkg_source 2>/dev/null)" = "${cs_deb}/debian trixie main" ]]
repo=$(DISTRO_ID=fedora VERSION_ID=43 tt_pkg_source)
[[ "${repo}" == *"baseurl=${cs_url}/rpm/fedora/43/\$basearch"* ]]
[[ "${repo}" == *"baseurl=${cs_url}/rpm/fedora/43/noarch"* ]]
[[ "$(grep -c "^gpgkey=${cs_key}$" <<< "${repo}")" = 2 ]]
[[ "$(grep -c "^gpgcheck=1$" <<< "${repo}")" = 2 ]]
[[ "$(grep -c "^repo_gpgcheck=1$" <<< "${repo}")" = 2 ]]
repo=$(DISTRO_ID=rhel VERSION_ID=9.4 tt_pkg_source)
[[ "${repo}" == *"baseurl=${cs_url}/rpm/el/9/\$basearch"* ]]
[[ "${repo}" == *"baseurl=${cs_url}/rpm/el/9/noarch"* ]]
for distro in ubuntu debian fedora rhel centos; do
	[[ "$(DISTRO_ID="${distro}" VERSION_ID=43 VERSION_CODENAME=noble tt_pkg_source 2>&1)" != *"ppa.tenstorrent.com"* ]]
done
rc=0
DISTRO_ID=arch tt_pkg_source > /dev/null || rc=$?
[[ "${rc}" -ne 0 ]]

# Key check: only a non-empty ASCII-armored public key is accepted.
apt_tmp=$(mktemp -d)
printf '%s\n' "-----BEGIN PGP PUBLIC KEY BLOCK-----" "" "mQGNBGk" "-----END PGP PUBLIC KEY BLOCK-----" > "${apt_tmp}/good.asc"
: > "${apt_tmp}/empty.asc"
printf '%s\n' "<!DOCTYPE html>" "<html><body>Not Found</body></html>" > "${apt_tmp}/page.html"
tt_key_file_ok "${apt_tmp}/good.asc"
for bad in empty.asc page.html missing.asc; do
	rc=0
	tt_key_file_ok "${apt_tmp}/${bad}" || rc=$?
	[[ "${rc}" -ne 0 ]]
done

# Source detection: only active one-line entries and enabled deb822 stanzas count.
cat > "${apt_tmp}/active.list" << EOF
deb [signed-by=/usr/share/keyrings/tenstorrent-main-archive-keyring.gpg] ${cs_url}/deb/ubuntu noble main
EOF
cat > "${apt_tmp}/commented.list" << EOF
# deb [signed-by=/etc/apt/keyrings/tenstorrent-main.asc] ${cs_url}/deb/ubuntu noble main
#deb ${cs_url}/deb/ubuntu noble main
deb-src ${cs_url}/deb/ubuntu noble main
EOF
cat > "${apt_tmp}/enabled.sources" << EOF
Types: deb
URIs: http://archive.ubuntu.com/ubuntu
Suites: noble
Components: main

Types: deb
URIs: ${cs_url}/deb/ubuntu
Suites: noble
Components: main
Signed-By: /etc/apt/keyrings/tenstorrent-main.asc
EOF
cat > "${apt_tmp}/disabled.sources" << EOF
Types: deb
URIs: ${cs_url}/deb/ubuntu
Suites: noble
Components: main
Enabled: no

Types: deb
URIs: http://archive.ubuntu.com/ubuntu
Suites: noble
Components: main
EOF
cat > "${apt_tmp}/commented.sources" << EOF
# Types: deb
# URIs: ${cs_url}/deb/ubuntu
# Suites: noble
EOF
[[ "$(tt_active_apt_sources "${cs_url}/deb" "${apt_tmp}/active.list")" = "${apt_tmp}/active.list" ]]
[[ "$(tt_active_apt_sources "${cs_url}/deb" "${apt_tmp}/enabled.sources")" = "${apt_tmp}/enabled.sources" ]]
[[ -z "$(tt_active_apt_sources "${cs_url}/deb" "${apt_tmp}/commented.list")" ]]
[[ -z "$(tt_active_apt_sources "${cs_url}/deb" "${apt_tmp}/disabled.sources")" ]]
[[ -z "$(tt_active_apt_sources "${cs_url}/deb" "${apt_tmp}/commented.sources")" ]]
[[ -z "$(tt_active_apt_sources "${cs_url}/deb" "${apt_tmp}/missing.list" "${apt_tmp}/*.sources-none")" ]]
[[ "$(tt_active_apt_sources "${cs_url}/deb" "${apt_tmp}/commented.list" "${apt_tmp}/active.list" \
	"${apt_tmp}/disabled.sources" "${apt_tmp}/enabled.sources" | wc -l)" -eq 2 ]]
rm -rf "${apt_tmp}"

# deb-src entries count only with --with-src; deb822 stanzas need a matching Types.
src_tmp=$(mktemp -d)
printf '%s\n' "deb-src ${cs_url}/deb/ubuntu noble main" > "${src_tmp}/src.list"
printf '%s\n' "Types: deb-src" "URIs: ${cs_url}/deb/ubuntu" "Suites: noble" > "${src_tmp}/src.sources"
[[ -z "$(tt_active_apt_sources "${cs_url}/deb" "${src_tmp}/src.list" "${src_tmp}/src.sources")" ]]
[[ "$(tt_active_apt_sources --with-src "${cs_url}/deb" "${src_tmp}/src.list" "${src_tmp}/src.sources" | wc -l)" -eq 2 ]]
rm -rf "${src_tmp}"

# Package source overrides: read from the environment when install.sh is loaded.
src_vars() {
	env "$@" bash -c "INSTALLER_SOURCE_ONLY=1 source '${INSTALLER}'; echo \"\${TT_PKG_REPO_URL} \${TT_PKG_KEY_URL}\""
}
staging="https://staging.example/tt"
[[ "$(src_vars)" = "${cs_url} ${cs_key}" ]]
[[ "$(src_vars TT_INSTALLER_REPO_BASE_URL="${cs_url}/" TT_INSTALLER_REPO_KEY_URL="${cs_key}")" = "${cs_url} ${cs_key}" ]]
# The key URL is derived only for the default base URL
[[ "$(src_vars TT_INSTALLER_REPO_BASE_URL="${cs_url}/")" = "${cs_url} ${cs_key}" ]]
[[ "$(src_vars TT_INSTALLER_REPO_BASE_URL="${staging}/" TT_INSTALLER_REPO_KEY_URL="${staging}/key.asc")" = "${staging} ${staging}/key.asc" ]]
[[ "$(src_vars TT_INSTALLER_REPO_BASE_URL="${staging}")" = "${staging} " ]]
[[ "$(src_vars TT_INSTALLER_REPO_KEY_URL="${staging}/key.asc")" = "${cs_url} ${staging}/key.asc" ]]
[[ -z "$(tt_check_pkg_source)" ]]
rc=0
out=$(TT_INSTALLER_REPO_BASE_URL="${staging}" bash -c "INSTALLER_SOURCE_ONLY=1 source '${INSTALLER}'; tt_check_pkg_source" 2>&1) || rc=$?
[[ "${rc}" -ne 0 && "${out}" == *"set TT_INSTALLER_REPO_KEY_URL too"* ]]
out=$(TT_INSTALLER_REPO_BASE_URL="${staging}" TT_INSTALLER_REPO_KEY_URL="${staging}/key.asc" bash -c \
	"INSTALLER_SOURCE_ONLY=1 source '${INSTALLER}'; tt_check_pkg_source
	DISTRO_ID=debian VERSION_CODENAME=trixie tt_pkg_source; DISTRO_ID=fedora VERSION_ID=43 tt_pkg_source")
[[ "${out}" == *"Using package repository ${staging} with signing key ${staging}/key.asc"* ]]
[[ "${out}" == *"deb [signed-by=/etc/apt/keyrings/tenstorrent-main.asc] ${staging}/deb/debian trixie main"* ]]
[[ "${out}" == *"baseurl=${staging}/rpm/fedora/43/\$basearch"* ]]
[[ "${out}" == *"gpgkey=${staging}/key.asc"* ]]
[[ "${out}" != *"dl.cloudsmith.io"* ]]

# migrate_legacy_tt_repos: turn off other ppa.tenstorrent.com sources.
# shellcheck disable=SC2317,SC2329
sudo() { "$@"; }
WORKDIR=$(mktemp -d)
mroot=$(mktemp -d)
mkdir -p "${mroot}/etc/apt/sources.list.d" "${mroot}/etc/yum.repos.d"
legacy_deb="deb [signed-by=/etc/apt/keyrings/tt-pkg-key.asc] https://ppa.tenstorrent.com/ubuntu/ noble main"
other_deb="deb http://archive.ubuntu.com/ubuntu noble main"
apt_d="${mroot}/etc/apt/sources.list.d"
yum_d="${mroot}/etc/yum.repos.d"
printf '%s\n' "${other_deb}" "${legacy_deb}" "deb-src https://ppa.tenstorrent.com/ubuntu/ noble main" > "${mroot}/etc/apt/sources.list"
printf '%s\n' "${legacy_deb}" > "${apt_d}/tenstorrent.list"
printf '%s\n' "# ${legacy_deb}" "${other_deb}" > "${apt_d}/commented.list"
printf '%s\n' "${other_deb}" > "${apt_d}/other.list"
printf '%s\n' "Types: deb" "URIs: https://ppa.tenstorrent.com/ubuntu/" "Suites: noble" > "${apt_d}/legacy.sources"
printf '%s\n' "Types: deb" "URIs: https://ppa.tenstorrent.com/ubuntu/" "Suites: noble" "" \
	"Types: deb" "URIs: http://archive.ubuntu.com/ubuntu" "Suites: noble" > "${apt_d}/mixed.sources"
printf '%s\n' "Types: deb" "URIs: https://ppa.tenstorrent.com/ubuntu/" "Suites: noble" "Enabled: no" > "${apt_d}/disabled.sources"
printf '%s\n' "[tt-old]" "baseurl=https://ppa.tenstorrent.com/fedora" > "${yum_d}/tt-old.repo"
printf '%s\n' "[tt-old]" "baseurl=https://ppa.tenstorrent.com/fedora" "" "[x]" "baseurl=https://example.org/x" > "${yum_d}/mixed.repo"
printf '%s\n' "[tt-off]" "baseurl=https://ppa.tenstorrent.com/fedora" "enabled=0" > "${yum_d}/off.repo"
printf '%s\n' "[fedora]" "baseurl=https://example.org/fedora" > "${yum_d}/fedora.repo"
printf '%s\n' "[Tenstorrent]" "baseurl=https://ppa.tenstorrent.com/fedora" > "${yum_d}/tenstorrent.repo"
[[ "$(tt_repo_file_state "${apt_d}/legacy.sources" ppa.tenstorrent.com)" = legacy ]]
[[ "$(tt_repo_file_state "${apt_d}/mixed.sources" ppa.tenstorrent.com)" = mixed ]]
[[ "$(tt_repo_file_state "${apt_d}/disabled.sources" ppa.tenstorrent.com)" = none ]]
[[ "$(tt_repo_file_state "${yum_d}/mixed.repo" ppa.tenstorrent.com)" = mixed ]]
[[ "$(tt_repo_file_state "${yum_d}/off.repo" ppa.tenstorrent.com)" = none ]]

migrate_out=$(migrate_legacy_tt_repos "${mroot}")
active() { grep -vE '^[[:space:]]*#' "$1"; }
# Old-site lines (deb and deb-src) are commented out, other lines stay, a backup is kept
[[ "$(active "${mroot}/etc/apt/sources.list")" = "${other_deb}" ]]
[[ "$(wc -l < "${mroot}/etc/apt/sources.list")" -eq 3 ]]
grep -qxF "${legacy_deb}" "${mroot}/etc/apt/sources.list.bak"
[[ "${migrate_out}" == *"Turned off the ppa.tenstorrent.com entries in ${mroot}/etc/apt/sources.list "* ]]
# Files with no active old-site entry, and the installer's own files, are not touched
[[ "$(cat "${apt_d}/commented.list")" = "$(printf '%s\n' "# ${legacy_deb}" "${other_deb}")" ]]
[[ "$(cat "${apt_d}/tenstorrent.list")" = "${legacy_deb}" ]]
for kept in "${apt_d}/commented.list" "${apt_d}/other.list" "${apt_d}/tenstorrent.list" "${apt_d}/disabled.sources" \
	"${apt_d}/mixed.sources" "${yum_d}/mixed.repo" "${yum_d}/off.repo" "${yum_d}/fedora.repo" "${yum_d}/tenstorrent.repo"; do
	[[ -f "${kept}" && ! -e "${kept}.bak" ]]
done
# Files whose active entries all use the old site are moved aside
[[ ! -e "${apt_d}/legacy.sources" && -f "${apt_d}/legacy.sources.bak" ]]
[[ ! -e "${yum_d}/tt-old.repo" && -f "${yum_d}/tt-old.repo.bak" ]]
[[ "${migrate_out}" == *"Turned off ${apt_d}/legacy.sources"* ]]
[[ "${migrate_out}" == *"Turned off ${yum_d}/tt-old.repo"* ]]
# Mixed files are reported, not changed
[[ "${migrate_out}" == *"${apt_d}/mixed.sources has active entries for ppa.tenstorrent.com and for other repositories, so the installer did not change it. apt-get update can fail"*"Remove the ppa.tenstorrent.com address from ${apt_d}/mixed.sources by hand"* ]]
[[ "${migrate_out}" == *"${yum_d}/mixed.repo has active entries for ppa.tenstorrent.com and for other repositories, so the installer did not change it. dnf can fail"*"Remove the ppa.tenstorrent.com address from ${yum_d}/mixed.repo by hand"* ]]
[[ "$(grep -c "Turned off" <<< "${migrate_out}")" -eq 3 ]]
# Idempotent: a second run turns nothing off and changes no file
snapshot() { (cd "${mroot}" && find . -type f -print0 | sort -z | xargs -0 cksum); }
before=$(snapshot)
migrate_out=$(migrate_legacy_tt_repos "${mroot}")
[[ "${migrate_out}" != *"Turned off"* ]]
[[ "$(snapshot)" = "${before}" ]]
rm -rf -- "${mroot}"

# Override values are checked before any change: http(s) URL, no blanks or control characters.
check_src() {
	env "$@" bash -c "INSTALLER_SOURCE_ONLY=1 source '${INSTALLER}'; tt_check_pkg_source" 2>&1
}
for bad in $'https://staging.example/tt\nx' "https://staging.example/a b" $'https://staging.example/\tx' "/" "-o/tmp/x" "ftp://staging.example/tt" \
	"https://staging.example/tt#x"; do
	rc=0
	out=$(check_src TT_INSTALLER_REPO_BASE_URL="${bad}" TT_INSTALLER_REPO_KEY_URL="${staging}/key.asc") || rc=$?
	[[ "${rc}" -ne 0 && "${out}" == *"TT_INSTALLER_REPO_BASE_URL cannot be used: "* ]]
	rc=0
	out=$(check_src TT_INSTALLER_REPO_BASE_URL="${staging}" TT_INSTALLER_REPO_KEY_URL="${bad}") || rc=$?
	[[ "${rc}" -ne 0 && "${out}" == *"TT_INSTALLER_REPO_KEY_URL cannot be used: "* ]]
done
rc=0
out=$(check_src TT_INSTALLER_REPO_BASE_URL="/") || rc=$?
[[ "${rc}" -ne 0 && "${out}" == *"it is empty after the trailing / is removed"* ]]
out=$(check_src TT_INSTALLER_REPO_BASE_URL="https://a b" TT_INSTALLER_REPO_KEY_URL="${staging}/key.asc") || true
[[ "${out}" == *"it has whitespace or control characters"* ]]
out=$(check_src TT_INSTALLER_REPO_KEY_URL="-o/tmp/x") || true
[[ "${out}" == *"it does not start with https:// or http://"* ]]
# apt cuts a written line at "#", and curl drops it: refused in both values
out=$(check_src TT_INSTALLER_REPO_BASE_URL="https://staging.example/tt#x" TT_INSTALLER_REPO_KEY_URL="${staging}/key.asc") || true
[[ "${out}" == *"TT_INSTALLER_REPO_BASE_URL cannot be used: it has a # character"* ]]
out=$(check_src TT_INSTALLER_REPO_KEY_URL="${staging}/key.asc#x") || true
[[ "${out}" == *"TT_INSTALLER_REPO_KEY_URL cannot be used: it has a # character"* ]]
# http:// is allowed (local mirrors), with a warning for each value
out=$(check_src TT_INSTALLER_REPO_BASE_URL="http://mirror.local/tt" TT_INSTALLER_REPO_KEY_URL="http://mirror.local/key.asc")
[[ "${out}" == *"TT_INSTALLER_REPO_KEY_URL uses http://, so the signing key is not protected in transit"* ]]
[[ "${out}" == *"TT_INSTALLER_REPO_BASE_URL uses http://, so the packages are not protected in transit"* ]]
[[ "$(check_src TT_INSTALLER_REPO_BASE_URL="${staging}" TT_INSTALLER_REPO_KEY_URL="${staging}/key.asc")" != *"not protected"* ]]

# Host match: only "://ppa.tenstorrent.com" followed by "/", a blank or the end, never in a comment or a path.
hroot=$(mktemp -d)
printf '%s\n' "Types: deb" "URIs: https://mirror.corp/ppa.tenstorrent.com/ubuntu" "Suites: noble" > "${hroot}/path.sources"
printf '%s\n' "Types: deb" "URIs: https://ppa.tenstorrent.com/ubuntu https://other.example/u" "Suites: noble" > "${hroot}/two.sources"
printf '%s\n' "Types: deb" "URIs: https://ppa.tenstorrent.com/ubuntu" "  https://other.example/u" "Suites: noble" > "${hroot}/fold.sources"
printf '%s\n' "Types: deb" "URIs: https://ppa.tenstorrent.com.other.example/u" "Suites: noble" > "${hroot}/suffix.sources"
printf '%s\n' "Types: deb" "URIs: HTTPS://PPA.Tenstorrent.com" "Suites: noble" > "${hroot}/upper.sources"
printf '%s\n' "[a]" "baseurl=https://ppa.tenstorrent.com/f,https://other.example/f" > "${hroot}/comma.repo"
printf '%s\n' "[a]" "baseurl=https://ppa.tenstorrent.com/f" "  https://other.example/f" > "${hroot}/fold.repo"
printf '%s\n' "[a]" "baseurl=https://other.example/f # ppa.tenstorrent.com" "; baseurl=https://ppa.tenstorrent.com/f" > "${hroot}/note.repo"
[[ "$(tt_repo_file_state "${hroot}/path.sources" ppa.tenstorrent.com)" = none ]]
[[ "$(tt_repo_file_state "${hroot}/two.sources" ppa.tenstorrent.com)" = mixed ]]
[[ "$(tt_repo_file_state "${hroot}/fold.sources" ppa.tenstorrent.com)" = mixed ]]
[[ "$(tt_repo_file_state "${hroot}/suffix.sources" ppa.tenstorrent.com)" = none ]]
[[ "$(tt_repo_file_state "${hroot}/upper.sources" ppa.tenstorrent.com)" = legacy ]]
[[ "$(tt_repo_file_state "${hroot}/comma.repo" ppa.tenstorrent.com)" = mixed ]]
[[ "$(tt_repo_file_state "${hroot}/fold.repo" ppa.tenstorrent.com)" = mixed ]]
[[ "$(tt_repo_file_state "${hroot}/note.repo" ppa.tenstorrent.com)" = none ]]
# A port after the host and user info before it still name the host
printf '%s\n' "Types: deb" "URIs: https://user@ppa.tenstorrent.com:8443/u" "Suites: noble" > "${hroot}/port.sources"
printf '%s\n' "[a]" "baseurl=https://u:p@ppa.tenstorrent.com:443/f" > "${hroot}/port.repo"
[[ "$(tt_repo_file_state "${hroot}/port.sources" ppa.tenstorrent.com)" = legacy ]]
[[ "$(tt_repo_file_state "${hroot}/port.repo" ppa.tenstorrent.com)" = legacy ]]
port_line="deb https://ppa.tenstorrent.com:443/ubuntu noble main"
user_line="deb https://u:p@ppa.tenstorrent.com/ubuntu noble main"
suffix_line="deb https://ppa.tenstorrent.com.evil.example/ubuntu noble main"
mirror_line="deb http://mirror.corp/ppa.tenstorrent.com/ubuntu noble main"
printf '%s\n' "${port_line}" "${user_line}" "${suffix_line}" "${mirror_line}" > "${hroot}/port.list"
[[ "$(tt_comment_legacy_lines "${hroot}/port.list" ppa.tenstorrent.com)" = "$(printf '%s\n' \
	"# tt-installer: ppa.tenstorrent.com is replaced: ${port_line}" "# tt-installer: ppa.tenstorrent.com is replaced: ${user_line}" \
	"${suffix_line}" "${mirror_line}")" ]]
comment_line="deb http://archive.ubuntu.com/ubuntu noble main # was ppa.tenstorrent.com"
path_line="deb http://mirror.corp/ppa.tenstorrent.com/ubuntu noble main"
comment_url_line="deb http://archive.ubuntu.com/ubuntu noble main # was https://ppa.tenstorrent.com/ubuntu"
legacy_note="deb https://ppa.tenstorrent.com/ubuntu/ noble main # old"
printf '%s\n' "${comment_line}" "${comment_url_line}" "${path_line}" "  ${legacy_note}" > "${hroot}/one.list"
[[ "$(tt_comment_legacy_lines "${hroot}/one.list" ppa.tenstorrent.com)" = "$(printf '%s\n' "${comment_line}" "${comment_url_line}" \
	"${path_line}" "# tt-installer: ppa.tenstorrent.com is replaced:   ${legacy_note}")" ]]
# A trailing comment is not an entry for tt_active_apt_sources either
printf '%s\n' "deb http://archive.ubuntu.com/ubuntu noble main # ${cs_url}/deb" > "${hroot}/note.list"
[[ -z "$(tt_active_apt_sources "${cs_url}/deb" "${hroot}/note.list")" ]]
rm -rf -- "${hroot}"

# Off values: apt reads no, false, off, 0, disable, without (any case); dnf reads 0, no, false, off.
vroot=$(mktemp -d)
for v in no No false OFF 0 disable without; do
	printf '%s\n' "Types: deb" "URIs: https://ppa.tenstorrent.com/ubuntu" "Suites: noble" "Enabled: ${v}" > "${vroot}/off.sources"
	[[ "$(tt_repo_file_state "${vroot}/off.sources" ppa.tenstorrent.com)" = none ]]
	printf '%s\n' "Types: deb" "URIs: ${cs_url}/deb/ubuntu" "Suites: noble" "Enabled: ${v}" > "${vroot}/cs.sources"
	[[ -z "$(tt_active_apt_sources "${cs_url}/deb" "${vroot}/cs.sources")" ]]
done
for v in yes true 1; do
	printf '%s\n' "Types: deb" "URIs: https://ppa.tenstorrent.com/ubuntu" "Suites: noble" "Enabled: ${v}" > "${vroot}/on.sources"
	[[ "$(tt_repo_file_state "${vroot}/on.sources" ppa.tenstorrent.com)" = legacy ]]
done
for v in 0 no False off " 0"; do
	printf '%s\n' "[a]" "baseurl=https://ppa.tenstorrent.com/f" "enabled =${v}" > "${vroot}/off.repo"
	[[ "$(tt_repo_file_state "${vroot}/off.repo" ppa.tenstorrent.com)" = none ]]
done
# dnf reads "disable" as on
for v in 1 yes disable; do
	printf '%s\n' "[a]" "baseurl=https://ppa.tenstorrent.com/f" "enabled=${v}" > "${vroot}/on.repo"
	[[ "$(tt_repo_file_state "${vroot}/on.repo" ppa.tenstorrent.com)" = legacy ]]
done
rm -rf -- "${vroot}"

# Backups are never overwritten; a symlinked .list file is reported, not replaced.
broot=$(mktemp -d)
b_apt="${broot}/etc/apt/sources.list.d"
b_yum="${broot}/etc/yum.repos.d"
mkdir -p "${b_apt}" "${b_yum}"
printf '%s\n' "${other_deb}" "${legacy_deb}" > "${broot}/etc/apt/sources.list"
printf '%s\n' "older backup" > "${broot}/etc/apt/sources.list.bak"
printf '%s\n' "Types: deb" "URIs: https://ppa.tenstorrent.com/ubuntu/" "Suites: noble" > "${b_apt}/legacy.sources"
printf '%s\n' "older backup" > "${b_apt}/legacy.sources.bak"
printf '%s\n' "older backup 1" > "${b_apt}/legacy.sources.1.bak"
printf '%s\n' "${legacy_deb}" > "${broot}/target.list"
ln -s "${broot}/target.list" "${b_apt}/link.list"
migrate_out=$(migrate_legacy_tt_repos "${broot}")
[[ "$(cat "${broot}/etc/apt/sources.list.bak")" = "older backup" ]]
[[ "$(cat "${broot}/etc/apt/sources.list.1.bak")" = "$(printf '%s\n' "${other_deb}" "${legacy_deb}")" ]]
[[ "${migrate_out}" == *"(backup: ${broot}/etc/apt/sources.list.1.bak)"* ]]
[[ "$(cat "${b_apt}/legacy.sources.bak")" = "older backup" && "$(cat "${b_apt}/legacy.sources.1.bak")" = "older backup 1" ]]
[[ ! -e "${b_apt}/legacy.sources" && "$(sed -n 2p "${b_apt}/legacy.sources.2.bak")" = "URIs: https://ppa.tenstorrent.com/ubuntu/" ]]
[[ "${migrate_out}" == *"(moved to ${b_apt}/legacy.sources.2.bak)"* ]]
[[ -L "${b_apt}/link.list" && "$(cat "${broot}/target.list")" = "${legacy_deb}" && ! -e "${b_apt}/link.list.bak" ]]
[[ "${migrate_out}" == *"${b_apt}/link.list is a symbolic link and has active ppa.tenstorrent.com entries"*"apt-get update can fail"* ]]
rm -rf -- "${broot}"

# install_tt_repos, real call order: the key is checked before any file changes.
# shellcheck disable=SC2317,SC2329
curl() {
	local out="" url=""
	while [[ $# -gt 0 ]]; do
		case "$1" in
			-o) out="$2"; shift ;;
			--url) url="$2"; shift ;;
		esac
		shift
	done
	echo "${url}" >> "${WORKDIR}/curl-calls"
	case "${fake_key}" in
		good) printf '%s\n' "-----BEGIN PGP PUBLIC KEY BLOCK-----" "" "mQGNBGk" "-----END PGP PUBLIC KEY BLOCK-----" > "${out}" ;;
		empty) : > "${out}" ;;
		fail) return 22 ;;
	esac
}
# shellcheck disable=SC2317,SC2329
apt_get() { :; }
iroot=$(mktemp -d)
i_apt="${iroot}/etc/apt/sources.list.d"
mkdir -p "${i_apt}" "${iroot}/etc/apt/keyrings" "${iroot}/etc/yum.repos.d"
printf '%s\n' "${legacy_deb}" > "${i_apt}/tenstorrent.list"
printf '%s\n' "${other_deb}" "${legacy_deb}" > "${i_apt}/shared.list"
printf '%s\n' "Types: deb" "URIs: https://ppa.tenstorrent.com/ubuntu/" "Suites: noble" > "${i_apt}/old.sources"
printf '%s\n' "[tt-old]" "baseurl=https://ppa.tenstorrent.com/fedora" > "${iroot}/etc/yum.repos.d/tt-old.repo"
: > "${iroot}/etc/apt/keyrings/tt-pkg-key.asc"
isnap() { (cd "${iroot}" && find . -print0 | sort -z | xargs -0 ls -ld --time-style=+ | awk '{ print $1, $5, $NF }'
	find . -type f -print0 | sort -z | xargs -0 cksum); }
before=$(isnap)
for distro in ubuntu fedora; do
	for fake_key in empty fail; do
		rc=0
		out=$(DISTRO_ID="${distro}" VERSION_CODENAME=noble VERSION_ID=43 install_tt_repos "${iroot}" 2>&1) || rc=$?
		[[ "${rc}" -ne 0 && "${out}" == *"Could not download a valid signing key from ${cs_key}. No package source or key file was changed."* ]]
		[[ "${out}" != *"Turned off"* ]]
		[[ "$(isnap)" = "${before}" ]]
	done
done
[[ "$(sort -u "${WORKDIR}/curl-calls")" = "${cs_key}" ]]
# A good key: old sources turned off, new source written, the unused old key removed
fake_key=good
out=$(DISTRO_ID=ubuntu VERSION_CODENAME=noble install_tt_repos "${iroot}" 2>&1)
[[ "$(cat "${i_apt}/tenstorrent.list")" = "${cs_deb}/ubuntu noble main" ]]
tt_key_file_ok "${iroot}/etc/apt/keyrings/tenstorrent-main.asc"
[[ "$(active "${i_apt}/shared.list")" = "${other_deb}" && -f "${i_apt}/shared.list.bak" ]]
[[ ! -e "${i_apt}/old.sources" && -f "${i_apt}/old.sources.bak" ]]
[[ ! -e "${iroot}/etc/apt/keyrings/tt-pkg-key.asc" ]]
[[ "${out}" == *"Removing the unused ppa.tenstorrent.com key"* ]]
# The old key stays while another active source still uses it
printf '%s\n' "${legacy_deb}" > "${i_apt}/tenstorrent.list"
printf '%s\n' "deb [signed-by=/etc/apt/keyrings/tt-pkg-key.asc] https://other.example/u noble main" > "${i_apt}/keyuser.list"
: > "${iroot}/etc/apt/keyrings/tt-pkg-key.asc"
out=$(DISTRO_ID=ubuntu VERSION_CODENAME=noble install_tt_repos "${iroot}" 2>&1)
[[ -f "${iroot}/etc/apt/keyrings/tt-pkg-key.asc" && "${out}" != *"Removing the unused"* ]]
# Another file already has the repo: no key download, no second source
rm -f "${i_apt}/keyuser.list" "${WORKDIR}/curl-calls"
printf '%s\n' "${cs_deb}/ubuntu noble main" > "${i_apt}/tenstorrent-main.list"
fake_key=fail
out=$(DISTRO_ID=ubuntu VERSION_CODENAME=noble install_tt_repos "${iroot}" 2>&1)
[[ ! -e "${WORKDIR}/curl-calls" && ! -e "${i_apt}/tenstorrent.list" ]]
[[ "${out}" == *"already set up in: ${i_apt}/tenstorrent-main.list"* ]]
# dnf: a good key writes tenstorrent.repo
fake_key=good
DISTRO_ID=fedora VERSION_ID=43 install_tt_repos "${iroot}" > /dev/null 2>&1
[[ "$(grep -c "^baseurl=${cs_url}/rpm/fedora/43/" "${iroot}/etc/yum.repos.d/tenstorrent.repo")" -eq 2 ]]
# A source file this user cannot read is skipped with a warning, not read with
# sudo, and keeps the old key in place. Root can read any file, so this needs a
# non-root user.
if [[ "${EUID}" -ne 0 ]]; then
	uroot=$(mktemp -d)
	u_apt="${uroot}/etc/apt/sources.list.d"
	mkdir -p "${u_apt}" "${uroot}/etc/apt/keyrings" "${uroot}/etc/yum.repos.d"
	printf '%s\n' "${legacy_deb}" > "${u_apt}/tenstorrent.list"
	printf '%s\n' "${legacy_deb}" > "${u_apt}/private.list"
	printf '%s\n' "Types: deb" "URIs: https://ppa.tenstorrent.com/ubuntu/" "Suites: noble" > "${u_apt}/private.sources"
	printf '%s\n' "[tt-old]" "baseurl=https://ppa.tenstorrent.com/fedora" > "${uroot}/etc/yum.repos.d/private.repo"
	: > "${uroot}/etc/apt/keyrings/tt-pkg-key.asc"
	chmod 000 "${u_apt}/private.list" "${u_apt}/private.sources" "${uroot}/etc/yum.repos.d/private.repo"
	[[ "$(tt_unreadable_files "${u_apt}/private.list" "${u_apt}/tenstorrent.list" "${u_apt}/missing.list")" = "${u_apt}/private.list" ]]
	[[ -z "$(tt_active_apt_sources ppa.tenstorrent.com "${u_apt}/private.list" "${u_apt}/private.sources" 2>&1)" ]]
	rc=0
	out=$(migrate_legacy_tt_repos "${uroot}" 2>&1) || rc=$?
	[[ "${rc}" -eq 0 ]]
	for f in "${u_apt}/private.list" "${u_apt}/private.sources" "${uroot}/etc/yum.repos.d/private.repo"; do
		[[ "${out}" == *"Cannot read ${f} as user $(id -un), so the installer did not check it"* ]]
		[[ -f "${f}" && ! -e "${f}.bak" ]]
	done
	[[ "${out}" == *"private.list as user"*"apt-get update can fail"* && "${out}" == *"private.repo as user"*"dnf can fail"* ]]
	[[ "${out}" != *"awk:"* ]]
	fake_key=good
	rc=0
	out=$(DISTRO_ID=ubuntu VERSION_CODENAME=noble install_tt_repos "${uroot}" 2>&1) || rc=$?
	[[ "${rc}" -eq 0 && "$(cat "${u_apt}/tenstorrent.list")" = "${cs_deb}/ubuntu noble main" ]]
	[[ -f "${uroot}/etc/apt/keyrings/tt-pkg-key.asc" && "${out}" != *"Removing the unused"* ]]
	chmod 600 "${u_apt}/private.list" "${u_apt}/private.sources" "${uroot}/etc/yum.repos.d/private.repo"
	rm -rf -- "${uroot}"
else
	echo "skipped: unreadable source file checks need a non-root user"
fi
rm -rf -- "${iroot}" "${WORKDIR}"
unset -f curl apt_get isnap check_src
unset -f sudo active snapshot src_vars

echo -e "\033[0;32mTests passed!\033[0m"
