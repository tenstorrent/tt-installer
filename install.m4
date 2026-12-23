#!/bin/bash
# shellcheck disable=SC2317
# shellcheck disable=SC2154

# SPDX-FileCopyrightText: © 2026 Tenstorrent AI ULC
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

# m4_ignore(
echo "This is just a script template, not the script (yet) - pass it to 'argbash' to fix this." >&2
exit 11 #)
# ARG_HELP([A one-stop-shop for installing the Tenstorrent stack])
# ARG_VERSION([echo "__INSTALLER_DEVELOPMENT_BUILD__"])
# ========================= Boolean Arguments =========================
# ARG_OPTIONAL_BOOLEAN([install-kmd],,[Kernel-Mode-Driver installation],[on])
# ARG_OPTIONAL_BOOLEAN([install-hugepages],,[Configure HugePages],[on])
# ARG_OPTIONAL_SINGLE([install-container-runtime],,[Container runtime to install: auto (install Docker unless a runtime is already present), podman, docker, none],[auto])
# ARG_OPTIONAL_BOOLEAN([install-metalium-container],,[Download and install Metalium container],[on])
# ARG_OPTIONAL_BOOLEAN([install-forge-container],,[Download and install Forge container],[off])
# ARG_OPTIONAL_BOOLEAN([install-tt-flash],,[Install tt-flash for updating device firmware],[on])
# ARG_OPTIONAL_BOOLEAN([install-tt-smi],,[Install tt-smi for device monitoring],[on])
# ARG_OPTIONAL_BOOLEAN([install-tt-topology],,[Install tt-topology (Wormhole only)],[off])
# ARG_OPTIONAL_BOOLEAN([install-tt-cli],,[Install tt-cli (the 'tt' command) as an isolated uv tool, pinned per installer release],[on])
# ARG_OPTIONAL_BOOLEAN([install-sfpi],,[Install SFPI],[on])
# ARG_OPTIONAL_BOOLEAN([install-inference-server],,[Install tt-inference-server],[on])
# ARG_OPTIONAL_BOOLEAN([install-studio],,[Install tt-studio],[on])
# ARG_OPTIONAL_BOOLEAN([pull-container-images],,[Pre-pull container images (Metalium/Forge) during install; if off (default), the wrapper scripts pull on first run instead],[off])

# =========================  Metalium Container Arguments =========================
# ARG_OPTIONAL_SINGLE([metalium-image-url],,[Container image URL to pull/run],[ghcr.io/tenstorrent/tt-metal/tt-metalium-ubuntu-22.04-release-amd64])
# ARG_OPTIONAL_SINGLE([metalium-image-tag],,[Tag (version) of the Metalium image],[latest-rc])
# ARG_OPTIONAL_SINGLE([metalium-container-script-dir],,[Directory where the helper wrapper will be written],["$HOME/.local/bin"])
# ARG_OPTIONAL_SINGLE([metalium-container-script-name],,[Name of the helper wrapper script],["tt-metalium"])
# ARG_OPTIONAL_BOOLEAN([install-metalium-models-container],,[Install additional TT-Metalium container for running model demos],[off])

# =========================  Forge Container Arguments =========================
# ARG_OPTIONAL_SINGLE([forge-image-url],,[Container image URL to pull/run],[ghcr.io/tenstorrent/tt-xla-slim])
# ARG_OPTIONAL_SINGLE([forge-image-tag],,[Tag (version) of the Forge image],[latest])
# ARG_OPTIONAL_SINGLE([forge-container-script-dir],,[Directory where the helper wrapper will be written],["$HOME/.local/bin"])
# ARG_OPTIONAL_SINGLE([forge-container-script-name],,[Name of the helper wrapper script],["tt-forge"])

# ========================= String Arguments =========================
# ARG_OPTIONAL_SINGLE([python-choice],,[Python setup strategy: active-venv, new-venv, system-python, pipx],[new-venv])
# ARG_OPTIONAL_BOOLEAN([use-uv],,[Use uv instead of pip for Python package installation],[on])
# ARG_OPTIONAL_SINGLE([python-version],,[Python version for a new venv (e.g. 3.12); requires --use-uv, which provisions it via uv],[3.12])
# ARG_OPTIONAL_SINGLE([reboot-option],,[Reboot policy after install: ask, never, always],[ask])
# ARG_OPTIONAL_SINGLE([update-firmware],,[Update TT device firmware: on, off, force],[force])
# ARG_OPTIONAL_SINGLE([github-token],,[Optional GitHub API auth token],[])

# ========================= Version Arguments =========================
# ARG_OPTIONAL_SINGLE([kmd-version],,[Specific version of TT-KMD to install],[])
# ARG_OPTIONAL_SINGLE([fw-version],,[Specific version of firmware to install],[])
# ARG_OPTIONAL_SINGLE([systools-version],,[Specific version of system tools to install],[])
# ARG_OPTIONAL_SINGLE([smi-version],,[Specific version of tt-smi to install],[])
# ARG_OPTIONAL_SINGLE([flash-version],,[Specific version of tt-flash to install],[])
# ARG_OPTIONAL_SINGLE([topology-version],,[Specific version of tt-topology to install],[])
# ARG_OPTIONAL_SINGLE([sfpi-version],,[Specific version of SFPI to install],[])
# ========================= Path Arguments =========================
# ARG_OPTIONAL_SINGLE([new-venv-location],,[Path for new Python virtual environment],[$HOME/.tenstorrent-venv])

# ========================= State File Arguments =========================
# ARG_OPTIONAL_SINGLE([versions],,[Version channel: 'release' (pin to golden versions baked into this release), 'rolling' (latest of everything), or a path to a .ttis file (full non-interactive import)],[release])
# ARG_OPTIONAL_SINGLE([export-schema],,[(Developer/CI) Export installer state to .ttis file after installation],[])


# ========================= Mode Arguments =========================
# ARG_OPTIONAL_BOOLEAN([mode-container],,[Enable container mode (skips KMD, HugePages, and SFPI, never reboots)],[off])
# ARG_OPTIONAL_BOOLEAN([mode-non-interactive],,[Enable non-interactive mode (no user prompts)],[off])
# ARG_OPTIONAL_BOOLEAN([dry-run],,[Preview the installation plan without executing mutations],[off])
# ARG_OPTIONAL_BOOLEAN([verbose],,[Enable verbose output for debugging])

# ARGBASH_GO

# [ <-- needed because of Argbash

# Logo
# Credit: figlet font slant by Glenn Chappell
LOGO=$(cat << "EOF"
   __                  __                             __
  / /____  ____  _____/ /_____  _____________  ____  / /_
 / __/ _ \/ __ \/ ___/ __/ __ \/ ___/ ___/ _ \/ __ \/ __/
/ /_/  __/ / / (__  ) /_/ /_/ / /  / /  /  __/ / / / /_
\__/\___/_/ /_/____/\__/\____/_/  /_/   \___/_/ /_/\__/
EOF
)

# Backward compatibility: --install-container-runtime once used "no"; it is
# now "none" to match the syntax of other arguments.
if [[ "${_arg_install_container_runtime}" = "no" ]]; then
	_arg_install_container_runtime="none"
fi

# If container mode is enabled, disable KMD, HugePages, SFPI, and firmware
# updates -- none of these are host-oriented actions a container should take
# shellcheck disable=SC2154
if [[ "${_arg_mode_container}" = "on" ]]; then
	_arg_install_kmd="off"
	_arg_install_hugepages="off" # Both KMD and HugePages must live on the host kernel
	_arg_install_container_runtime="none" # No container runtime in container
	_arg_install_sfpi="off"
	_arg_reboot_option="never" # Do not reboot
	_arg_update_firmware="off" # Firmware lives on the host, not the container
fi

PIPX_ENSUREPATH_EXTRAS="${TT_PIPX_ENSUREPATH_EXTRAS:- }"
PIPX_INSTALL_EXTRAS="${TT_PIPX_INSTALL_EXTRAS:- }"

# ========================= Main Script =========================

# A source-only load is used by the unit tests. It must not create a temporary
# directory, redirect the caller's file descriptors, or invoke main.
INSTALLER_SOURCE_ONLY="${INSTALLER_SOURCE_ONLY:-0}"
if [[ "${INSTALLER_SOURCE_ONLY}" = "1" && "${BASH_SOURCE[0]}" = "$0" ]]; then
	printf '%s\n' "INSTALLER_SOURCE_ONLY is only valid when sourcing install.sh" >&2
	exit 2
fi
if [[ "${INSTALLER_SOURCE_ONLY}" = "1" ]]; then
	WORKDIR="${TMPDIR:-/tmp}/tt-installer-source"
	LOG_FILE="/dev/null"
else
	# Create working directory
	TMP_DIR_TEMPLATE="tenstorrent_install_XXXXXX"
	WORKDIR=$(mktemp -d -p "${TMPDIR:-/tmp}" "${TMP_DIR_TEMPLATE}")

	# Initialize logging
	LOG_FILE="${WORKDIR}/install.log"
	# Redirect stdout to the logfile.
	# Removes color codes and prepends the date
	exec > >( \
			tee >( \
					stdbuf -o0 \
							sed 's/\x1B\[[0-9;]*[A-Za-z]//g' | \
							xargs -d '\n' -I {} date '+[%F %T] {}' \
						> "${LOG_FILE}" \
						) \
			)
	exec 2>&1
	cleanup_dry_run_workdir() {
		if [[ "${_arg_dry_run:-off}" = "on" ]]; then
			rm -rf -- "${WORKDIR}"
		fi
	}
	trap cleanup_dry_run_workdir EXIT
fi

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Pinned installer-golden-versions release tag. Bump here to adopt a new golden
# matrix; the Golden Matrix CI workflow reads this value out of install.m4.
readonly TTIS_GOLDEN_VERSIONS_TAG="v7.0.0"
readonly METALIUM_MODELS_IMAGE_URL="ghcr.io/tenstorrent/tt-metal/tt-metalium-ubuntu-22.04-release-models-amd64"
readonly METALIUM_MODELS_IMAGE_TAG="latest-rc"

# Tenstorrent package repository (Cloudsmith tenstorrent/main) and its signing
# key. It replaces ppa.tenstorrent.com, which older installers used.
# TT_INSTALLER_REPO_BASE_URL and TT_INSTALLER_REPO_KEY_URL point a run at another
# repo with the same layout (e.g. a staging repo). The key URL is derived only
# for the default base URL: a Cloudsmith key file name holds the key ID, so for
# any other base URL the key URL must be given. tt_check_pkg_source checks both
# values (http(s) URL, no blanks) before any change.
readonly TT_PKG_DEFAULT_REPO_URL="https://dl.cloudsmith.io/public/tenstorrent/main"
readonly TT_PKG_DEFAULT_KEY_URL="${TT_PKG_DEFAULT_REPO_URL}/gpg.A10C91B6048E337B.key"
TT_PKG_REPO_URL="${TT_INSTALLER_REPO_BASE_URL:-${TT_PKG_DEFAULT_REPO_URL}}"
TT_PKG_REPO_URL="${TT_PKG_REPO_URL%/}"
TT_PKG_KEY_URL="${TT_INSTALLER_REPO_KEY_URL:-}"
if [[ -z "${TT_PKG_KEY_URL}" && "${TT_PKG_REPO_URL}" = "${TT_PKG_DEFAULT_REPO_URL}" ]]; then
	TT_PKG_KEY_URL="${TT_PKG_DEFAULT_KEY_URL}"
fi
readonly TT_PKG_REPO_URL TT_PKG_KEY_URL
readonly TT_APT_KEYRING="/etc/apt/keyrings/tenstorrent-main.asc"
# Key file that older installers wrote for ppa.tenstorrent.com
readonly TT_LEGACY_APT_KEYRING="/etc/apt/keyrings/tt-pkg-key.asc"

# Pinned uv release and the SHA-256 of that release's uv-installer.sh. The
# installer script is verified against this hash before it runs (it in turn
# verifies the uv binary against its own embedded checksums), so both values
# must move together. Bump with `make bump-uv`, which cross-checks the hash
# from two origins and refuses non-immutable upstream releases.
readonly UV_VERSION="0.12.5"
readonly UV_INSTALLER_SHA256="504511fbbbd811aeaba6738abc79408956b6c7da0ca35437b3dcc24a41efc111"

# Pinned tt-cli release. tt-cli is the PyPI package "tenstorrent" (it provides
# the `tt` command) and is installed as an isolated uv tool, never into the
# Tenstorrent venv, so it can manage its own environment (`tt self update`).
# Bump with `make bump-tt-cli`, which checks the release exists on PyPI.
readonly TT_CLI_PACKAGE="tenstorrent"
readonly TT_CLI_VERSION="1.2.2"

# ttis.sh is inlined here at build time (see scripts/inline-ttis.sh), replacing
# the placeholder line below with the body of ttis.sh between its TTIS_INLINE
# markers. This keeps the released install.sh a single self-contained file so it
# runs via `bash -c "$(curl ... install.sh)"` with no second file to fetch.
# ttis.sh provides TTIS_PACKAGE_MAP (used to build package_registry) and the
# ttis_* functions used by --versions / --export-schema.
# __TTIS_INLINE__

# argbash workaround: close square brackets ]]]]]

# log messages to terminal (with color)
log() {
	local msg="[INFO] $1"
	echo -e "${GREEN}${msg}${NC}"  # Color output to terminal
}

# log errors
error() {
	local msg="[ERROR] $1"
	echo -e "${RED}${msg}${NC}"
}

# log an error and then exit
error_exit() {
    error "$1"
    exit 1
}

# log warnings
warn() {
	local msg="[WARNING] $1"
	echo -e "${YELLOW}${msg}${NC}"
}

check_has_sudo_perms() {
	if ! sudo true; then
		error "Cannot use sudo, exiting..."
		exit 1
	fi
}

# Seconds apt-get waits for the dpkg lock before giving up. Ubuntu's
# unattended-upgrades or the apt daily timer can hold the lock when we run.
APT_LOCK_TIMEOUT=120

# Wrapper for all apt-get invocations:
# - Waits up to APT_LOCK_TIMEOUT seconds for the dpkg lock instead of aborting
#   immediately, and explains what to do if the wait still times out.
# - Allows downgrades on install, needed when pinned versions (the 'release'
#   channel or an imported .ttis file) are older than what is installed.
apt_get() {
	local apt_status=0
	local apt_log="${WORKDIR}/apt-last-run.log"
	local apt_opts=("-o" "DPkg::Lock::Timeout=${APT_LOCK_TIMEOUT}")
	if [[ "${1:-}" == "install" ]]; then
		apt_opts+=("--allow-downgrades")
	fi
	# 2>&1 keeps apt's errors in the tee'd log so we can detect a lock timeout
	sudo DEBIAN_FRONTEND=noninteractive apt-get "${apt_opts[@]}" "$@" 2>&1 | tee "${apt_log}" || apt_status=$?
	if [[ "${apt_status}" -ne 0 ]] && grep -Eq "Could not get lock|Unable to acquire the dpkg" "${apt_log}"; then
		error "apt-get could not acquire the dpkg lock after waiting ${APT_LOCK_TIMEOUT} seconds."
		error "Another package manager process is holding it — usually Ubuntu's unattended-upgrades or the apt daily timer."
		error "See what holds the lock with: sudo fuser -v /var/lib/dpkg/lock-frontend /var/lib/dpkg/lock"
		error "Wait for it to finish (or stop it with 'sudo systemctl stop unattended-upgrades'), then re-run this installer."
	fi
	return "${apt_status}"
}

detect_distro() {
	# shellcheck disable=SC1091 # Always present
local os_release_file="${TT_INSTALLER_OS_RELEASE:-/etc/os-release}"
	if [[ -f "${os_release_file}" ]]; then
		# shellcheck source=/etc/os-release
		. "${os_release_file}"
		DISTRO_ID=${ID}
		case ${DISTRO_ID} in
			ubuntu|debian|fedora|rhel|centos)
				;; # It's a known distro, do nothing.
			*)
				# Could be a derivative distribution, check ID_LIKE
				if [[ -n "${ID_LIKE:-}" ]]; then
					# ID_LIKE can be a space-separated list. Check each of them.
					for id_like_distro in ${ID_LIKE}; do
						case ${id_like_distro} in
							ubuntu|debian|fedora|rhel)
								DISTRO_ID=${id_like_distro}
								break # Use the first one found.
								;;
						esac
					done
				fi
				;;
		esac
		# Set package manager based on distribution
		case "${DISTRO_ID}" in
			"ubuntu"|"debian")
				PKG_MANAGER="apt-get"
				;;
			"fedora"|"rhel"|"centos")
				PKG_MANAGER="dnf"
				;;
			*)
				error "Unsupported distribution: ${DISTRO_ID}"
				exit 1
				;;
		esac
	else
		error "Cannot detect Linux distribution"
		exit 1
	fi
}

# Normalize and validate option values before any operation can be selected.
# This function intentionally only changes _arg_* values and returns an error.
normalize_options() {
	case "${_arg_install_container_runtime}" in
		no) _arg_install_container_runtime="none" ;;
		auto|podman|docker|none) ;;
		*) error "Invalid container runtime option: ${_arg_install_container_runtime}"; return 1 ;;
	esac
	case "${_arg_update_firmware}" in
		on|off|force) ;;
		*) error "Invalid firmware option: ${_arg_update_firmware}"; return 1 ;;
	esac
	case "${_arg_python_choice}" in
		active-venv|new-venv|system-python|pipx) ;;
		*) error "Invalid Python strategy: ${_arg_python_choice}"; return 1 ;;
	esac
	case "${_arg_reboot_option}" in
		ask|never|always) ;;
		*) error "Invalid reboot option: ${_arg_reboot_option}"; return 1 ;;
	esac

	if [[ "${_arg_mode_container}" = "on" ]]; then
		_arg_install_kmd="off"
		_arg_install_hugepages="off"
		_arg_install_container_runtime="none"
		_arg_install_sfpi="off"
		_arg_reboot_option="never"
	fi
}

# Resolve the distro-specific base package set without installing anything.
resolve_base_packages() {
	BASE_BOOTSTRAP_PACKAGES=()
	BASE_SYSTEM_PACKAGES=()
	case "${DISTRO_ID}" in
		ubuntu)
			if version_at_least "${VERSION_ID:-0}" 24.04; then
				# rustup is packaged from noble on and conflicts with cargo/rustc, so it replaces them.
				BASE_SYSTEM_PACKAGES=(git python3-pip dkms rustup pipx jq protobuf-compiler)
			else
				BASE_SYSTEM_PACKAGES=(git python3-pip dkms cargo rustc pipx jq protobuf-compiler)
			fi
			;;
		debian)
			if version_at_least "${VERSION_ID:-0}" 13; then
				# From trixie on, rustup is packaged (and conflicts with the very old cargo/rustc).
				BASE_SYSTEM_PACKAGES=(git python3-pip dkms rustup pipx jq protobuf-compiler)
			else
				# On older Debian, packaged cargo and rustc are very old. Users must install them another way.
				BASE_SYSTEM_PACKAGES=(git python3-pip dkms pipx jq protobuf-compiler)
			fi
			;;
		fedora)
			BASE_SYSTEM_PACKAGES=(git python3-pip python3-devel dkms cargo rust pipx jq protobuf-compiler) ;;
		rhel|centos)
			BASE_BOOTSTRAP_PACKAGES=(epel-release)
			BASE_SYSTEM_PACKAGES=(git python3-pip python3-devel dkms cargo rust pipx jq protobuf-compiler) ;;
		*) error "Unsupported distribution: ${DISTRO_ID}"; return 1 ;;
	esac
}

# Build the package registry from the single package map and imported extras.
build_package_registry() {
	declare -gA package_registry=()
	local entry pkg type install_var version_var
	for entry in "${TTIS_PACKAGE_MAP[@]}"; do
		IFS='|' read -r pkg type install_var version_var <<< "${entry}"
		package_registry["${pkg}"]="${pkg}|${!install_var}|${!version_var}|${type}"
	done
	for entry in "${TTIS_IMPORTED_PACKAGES[@]+${TTIS_IMPORTED_PACKAGES[@]}}"; do
		IFS='|' read -r pkg install_var version type <<< "${entry}"
		package_registry["${pkg}"]="${pkg}|${install_var}|${version}|${type}"
	done
}

# Convert the registry into package-manager and Python action lists. This is a
# formatting step only; package managers are invoked later by main.
resolve_package_actions() {
	SYSTEM_PACKAGES=()
	PYTHON_PACKAGES=()
	local key pkg install_flag version type
	for key in "${!package_registry[@]}"; do
		IFS='|' read -r pkg install_flag version type <<< "${package_registry[${key}]}"
		[[ "${install_flag}" = "on" ]] || continue
		case "${type}" in
			system)
				if [[ -z "${version}" ]]; then
					SYSTEM_PACKAGES+=("${pkg}")
				elif [[ "${PKG_MANAGER}" = "apt-get" ]]; then
					SYSTEM_PACKAGES+=("${pkg}=${version}")
				elif [[ "${PKG_MANAGER}" = "dnf" ]]; then
					SYSTEM_PACKAGES+=("${pkg}-${version}")
				else
					SYSTEM_PACKAGES+=("${pkg}")
				fi
				;;
			python)
				if [[ -z "${version}" ]]; then
					PYTHON_PACKAGES+=("${pkg}")
				else
					PYTHON_PACKAGES+=("${pkg}==${version}")
				fi
				;;
		esac
	done
	if [[ ${#SYSTEM_PACKAGES[@]} -gt 0 ]]; then
		mapfile -t SYSTEM_PACKAGES < <(printf '%s\n' "${SYSTEM_PACKAGES[@]}" | LC_ALL=C sort)
	fi
	if [[ ${#PYTHON_PACKAGES[@]} -gt 0 ]]; then
		mapfile -t PYTHON_PACKAGES < <(printf '%s\n' "${PYTHON_PACKAGES[@]}" | LC_ALL=C sort)
	fi
}

disable_unused_container_runtime() {
	if [[ "${_arg_install_metalium_container}" = "off" \
		&& "${_arg_install_metalium_models_container}" = "off" \
		&& "${_arg_install_forge_container}" = "off" ]]; then
		_arg_install_container_runtime="none"
	fi
}

# Resolve the requested runtime using read-only command discovery only.
resolve_container_runtime() {
	RESOLVED_CONTAINER_RUNTIME="${_arg_install_container_runtime}"
	CONTAINER_RUNTIME_PRESENT=0
	CONTAINER_PULL_PREFIX=""
	CONTAINER_CLI=""
	if [[ "${RESOLVED_CONTAINER_RUNTIME}" = "auto" ]]; then
		if command -v docker >/dev/null 2>&1; then
			local docker_version
			docker_version=$(docker --version 2>/dev/null || true)
			if [[ "${docker_version,,}" == *podman* ]]; then
				RESOLVED_CONTAINER_RUNTIME="podman"
			else
				RESOLVED_CONTAINER_RUNTIME="docker"
			fi
			CONTAINER_RUNTIME_PRESENT=1
		elif command -v podman >/dev/null 2>&1; then
			RESOLVED_CONTAINER_RUNTIME="podman"
			CONTAINER_RUNTIME_PRESENT=1
		else
			RESOLVED_CONTAINER_RUNTIME="docker"
		fi
	elif command -v "${RESOLVED_CONTAINER_RUNTIME}" >/dev/null 2>&1; then
		CONTAINER_RUNTIME_PRESENT=1
	fi
	case "${RESOLVED_CONTAINER_RUNTIME}" in
		docker) CONTAINER_CLI="docker" ;;
		podman) CONTAINER_CLI="podman" ;;
		none)
			if command -v docker >/dev/null 2>&1; then
				local docker_version
				docker_version=$(docker --version 2>/dev/null || true)
				if [[ "${docker_version,,}" == *podman* ]]; then
					CONTAINER_CLI="podman"
				else
					CONTAINER_CLI="docker"
				fi
				CONTAINER_RUNTIME_PRESENT=1
			elif command -v podman >/dev/null 2>&1; then
				CONTAINER_CLI="podman"
				CONTAINER_RUNTIME_PRESENT=1
			fi
			;;
	esac
	if [[ "${CONTAINER_CLI}" = "docker" && "${CONTAINER_RUNTIME_PRESENT}" = "1" ]]; then
		if ! docker info >/dev/null 2>&1; then CONTAINER_PULL_PREFIX="sudo"; fi
	fi
}

# Resolve firmware policy independently from firmware download/flash actions.
resolve_firmware_action() {
	case "${_arg_update_firmware}" in
		off) RESOLVED_FIRMWARE_ACTION="skip" ;;
		on) RESOLVED_FIRMWARE_ACTION="update" ;;
		force) RESOLVED_FIRMWARE_ACTION="force-flash" ;;
		*) error "Invalid firmware option: ${_arg_update_firmware}"; return 1 ;;
	esac
}

render_install_plan() {
	local arch="${TT_INSTALLER_ARCH:-$(uname -m)}"
	local kernel="${TT_INSTALLER_KERNEL:-$(uname -r)}"
	local metalium_image_action="disabled"
	local models_image_action="disabled"
	local forge_image_action="disabled"
	if [[ "${_arg_install_metalium_container}" = "on" ]]; then
		metalium_image_action="deferred until first wrapper run"
		[[ "${_arg_pull_container_images}" = "on" ]] && metalium_image_action="pull during install"
	fi
	if [[ "${_arg_install_metalium_models_container}" = "on" ]]; then
		models_image_action="deferred until first wrapper run"
		[[ "${_arg_pull_container_images}" = "on" ]] && models_image_action="pull during install"
	fi
	if [[ "${_arg_install_forge_container}" = "on" ]]; then
		forge_image_action="deferred until first wrapper run"
		[[ "${_arg_pull_container_images}" = "on" ]] && forge_image_action="pull during install"
	fi
	local tt_cli_detail=""
	if [[ "${_arg_install_tt_cli}" = "on" ]]; then
		tt_cli_detail=" (${TT_CLI_PACKAGE}==${TT_CLI_VERSION}, isolated uv tool)"
	fi
	if [[ -z "${CONTAINER_CLI}" ]]; then
		metalium_image_action="disabled"
		models_image_action="disabled"
		forge_image_action="disabled"
	fi
	echo -e "${YELLOW}==== DRY-RUN: Installation Preview ====${NC}"
	echo "Action execution: suppressed"
	echo "Platform: ${DISTRO_ID} ${VERSION_ID:-unknown} (${PKG_MANAGER})"
	echo "Architecture: ${arch}"
	echo "Kernel: ${kernel}"
	echo "Bootstrap packages: ${BASE_BOOTSTRAP_PACKAGES[*]:-none}"
	echo "System packages: ${BASE_SYSTEM_PACKAGES[*]}"
	echo "TT system packages: ${SYSTEM_PACKAGES[*]:-none}"
	echo "Python packages: ${PYTHON_PACKAGES[*]:-none}"
	echo "tt-cli: ${_arg_install_tt_cli}${tt_cli_detail}"
	echo "HugePages: ${_arg_install_hugepages}"
	echo "Firmware: ${RESOLVED_FIRMWARE_ACTION} ${_arg_fw_version:-latest}"
	echo "Privileged operations: suppressed (sudo, package manager, DKMS, modprobe, tt-flash, reboot)"
	echo "Containers: runtime=${RESOLVED_CONTAINER_RUNTIME} present=${CONTAINER_RUNTIME_PRESENT} command=${CONTAINER_CLI:-none}"
	echo "Metalium image: ${_arg_metalium_image_url}:${_arg_metalium_image_tag} (${metalium_image_action})"
	echo "Metalium Models image: ${METALIUM_MODELS_IMAGE_URL}:${METALIUM_MODELS_IMAGE_TAG} (${models_image_action})"
	echo "Forge image: ${_arg_forge_image_url}:${_arg_forge_image_tag} (${forge_image_action})"
	echo "Inference Server: ${_arg_install_inference_server}"
	echo "Studio: ${_arg_install_studio}"
	echo "Python strategy: ${_arg_python_choice}"
	echo "Reboot: suppressed (${_arg_reboot_option})"
	echo "Export: suppressed${_arg_export_schema:+ (${_arg_export_schema})}"
	if [[ "${_arg_mode_container}" = "off" ]]; then
		render_qb2_fix_plan
	fi
}

# True when dotted version ${1} (e.g. VERSION_ID "24.04" or "13") is at least ${2}.
version_at_least() {
	[[ "$(printf '%s\n%s\n' "${2}" "${1}" | sort -V | head -n 1)" = "${2}" ]]
}

# Fetch the golden .ttis schema for this distro from the pinned
# tt-sw-manifest release. The release publishes one asset per
# distro/version named "<distro_id>-<version_id>.ttis", so we download that file
# directly. On success, sets GOLDEN_SCHEMA_FILE to its path and returns 0.
# Returns non-zero (with a warning) if no matching asset exists (HTTP error) —
# callers fall back to rolling versions. Requires detect_distro to have run.
fetch_golden_schema() {
	local asset="${DISTRO_ID}-${VERSION_ID}.ttis"
	local dest="${WORKDIR}/${asset}"
	local url="https://github.com/tenstorrent/tt-sw-manifest/releases/download/${TTIS_GOLDEN_VERSIONS_TAG}/${asset}"

	if ! curl -fsSL "${url}" -o "${dest}"; then
		warn "No golden versions file for ${DISTRO_ID} ${VERSION_ID} in release ${TTIS_GOLDEN_VERSIONS_TAG}"
		return 1
	fi

	GOLDEN_SCHEMA_FILE="${dest}"
	return 0
}

# Function to verify download
verify_download() {
	local file=$1
	if [[ ! -f "${file}" ]]; then
		error "Download failed: ${file} not found"
		exit 1
	fi
}

# Function to prompt for yes/no
confirm() {
	# In non-interactive mode, always return true
	if [[ "${_arg_mode_non_interactive}" = "on" ]]; then
		return 0
	fi

	while true; do
		read -rp "$1 [Y/n] " yn
		case ${yn} in
			[Nn]* ) echo && return 1;;
			[Yy]* | "" ) echo && return 0;;
			* ) echo "Please answer yes or no.";;
		esac
	done
}

set_non_interactive_defaults() {
	if [[ "${_arg_mode_non_interactive}" = "on" ]] && [[ "${_arg_reboot_option}" = "ask" ]]; then
		_arg_reboot_option="never" # Do not reboot in non-interactive mode
	fi
}

# True when the user explicitly passed the given option on the command line
# (matches both "--opt" and "--opt=value" forms). Used to decide whether to
# announce settings that happen to match the installer's defaults.
arg_was_passed() {
	local opt="$1" arg
	for arg in "${ORIGINAL_ARGS[@]+"${ORIGINAL_ARGS[@]}"}"; do
		if [[ "${arg}" == "${opt}" || "${arg}" == "${opt}="* ]]; then
			return 0
		fi
	done
	return 1
}

maybe_enable_default_mode() {
	# Respect already-set non-interactive mode
	if [[ "${_arg_mode_non_interactive}" = "on" ]]; then
		return
	fi

	log "Would you like to proceed with the default installation?"
	log "Selecting yes enables non-interactive mode and continues with default options."
	if confirm "Proceed with default installation (recommended for most users)"; then
		_arg_mode_non_interactive="on"
		set_non_interactive_defaults
		log "Default installation selected. Continuing in non-interactive mode."
	fi
}

# Function to check if uv is installed
check_uv_installed() {
	command -v uv &> /dev/null
}

# Install uv (used when --use-uv is set but uv is not already present).
# Fetches the pinned release's installer from GitHub (astral.sh is unreachable
# from some networks, e.g. returns 403 behind restrictive egress) and verifies
# it against UV_INSTALLER_SHA256 before running it; the installer then verifies
# the uv binary against its own embedded checksums. A failed download falls
# back to the same pinned version from PyPI via pipx (already a base package);
# a hash mismatch means the script is not the one we pinned and is always a
# hard error, never a fallback. Both paths install uv into ~/.local/bin.
install_uv() {
	log "Installing uv ${UV_VERSION}"
	local uv_installer="${WORKDIR}/uv-installer.sh"
	if curl -fsSL -o "${uv_installer}" \
		"https://github.com/astral-sh/uv/releases/download/${UV_VERSION}/uv-installer.sh"; then
		echo "${UV_INSTALLER_SHA256}  ${uv_installer}" | sha256sum --check --quiet - \
			|| error_exit "uv installer failed SHA-256 verification (expected ${UV_INSTALLER_SHA256}); refusing to run it"
		sh "${uv_installer}"
		# uv-installer.sh adds ~/.local/bin to the shell RC files itself; remember
		# that so install_tt_cli does not append a second, redundant snippet.
		UV_INSTALLER_MODIFIED_SHELL=1
	else
		warn "Could not download the uv installer from GitHub, installing uv ${UV_VERSION} from PyPI with pipx"
		pipx install "uv==${UV_VERSION}"
	fi
	# uv installs to ~/.local/bin by default; make it visible this session
	export PATH="${HOME}/.local/bin:${PATH}"
	check_uv_installed || error_exit "uv installation failed"
}

# Install tt-cli as an isolated uv tool, pinned to TT_CLI_VERSION.
# uv is required here regardless of --use-uv (which only governs how the
# tt-smi/tt-flash Python packages are installed): the tool gets its own venv
# under uv's tool directory and the `tt` entry point is linked into uv's tool
# bin directory (~/.local/bin by default), so it is available globally and is
# independent of the Python environment chosen in get_python_choice. uv
# replaces an existing tool environment whose pinned version differs, so
# re-running the installer always converges on the pinned release.
install_tt_cli() {
	log "Installing tt-cli ${TT_CLI_VERSION} as a uv tool"
	# PATH as the user started with; install_uv exports ~/.local/bin for this
	# session only, which would mask a shell RC that still lacks it.
	local path_before="${PATH}"
	if ! check_uv_installed; then
		install_uv
	fi
	uv tool install "${TT_CLI_PACKAGE}==${TT_CLI_VERSION}" || error_exit "tt-cli installation failed"

	local tool_bin_dir
	tool_bin_dir="$(uv tool dir --bin 2>/dev/null || echo "${HOME}/.local/bin")"
	if [[ ":${path_before}:" != *":${tool_bin_dir}:"* ]]; then
		if [[ "${UV_INSTALLER_MODIFIED_SHELL:-0}" != "1" || "${tool_bin_dir}" != "${HOME}/.local/bin" ]]; then
			# uv tool update-shell no-ops when the directory is already on the
			# current PATH, so evaluate it against the user's original PATH.
			PATH="${path_before}" "$(command -v uv)" tool update-shell \
				|| warn "Could not update your shell configuration; add ${tool_bin_dir} to your PATH manually"
		fi
		warn "${tool_bin_dir} was not in your PATH. Restart your shell before running 'tt'."
	fi
	log "tt-cli installation completed"
}

# Get Python installation choice interactively or use default
get_python_choice() {
	PYTHON_CHOICE="${_arg_python_choice}"

	# In non-interactive mode, use the provided argument
	if [[ "${_arg_mode_non_interactive}" = "on" ]]; then
		log "Non-interactive mode, using Python installation method: ${PYTHON_CHOICE}"
	else
		log "How would you like to install Python packages?"
		# Interactive mode - show current choice and allow override
		while true; do
			echo "1) active-venv: Use the active virtual environment"
			echo "2) new-venv: [DEFAULT] Create a new Python virtual environment (venv) at ${_arg_new_venv_location}"
			echo "3) system-python: Use the system pathing, available for multiple users. *** NOT RECOMMENDED UNLESS YOU ARE SURE ***"
			echo "4) pipx: Use pipx for isolated package installation"
			read -rp "Enter your choice (1-4) or press enter for default (${_arg_python_choice}): " user_choice
			echo # newline

			# If user provided no value, use default and exit
			if [[ -z "${user_choice}" ]]; then
				break
			fi

			# Process user choice
			case "${user_choice}" in
				1|active-venv)
					PYTHON_CHOICE="active-venv"
					break
					;;
				2|new-venv)
					PYTHON_CHOICE="new-venv"
					break
					;;
				3|system-python)
					PYTHON_CHOICE="system-python"
					break
					;;
				4|pipx)
					PYTHON_CHOICE="pipx"
					break
					;;
				*)
					warn "Invalid choice '${user_choice}'. Please try again."
					;;
			esac
		done
	fi

	# Validate --use-uv flag
	if [[ "${_arg_use_uv}" = "on" ]]; then
		if [[ "${PYTHON_CHOICE}" = "pipx" ]]; then
			warn "--use-uv is not compatible with pipx, ignoring --use-uv flag"
			_arg_use_uv="off"
		else
			if ! check_uv_installed; then
				install_uv
			fi
			log "Using uv instead of pip for package installation"
		fi
	fi

	if [[ -n "${_arg_python_version}" && "${_arg_use_uv}" != "on" ]]; then
		warn "--python-version is only honored with --use-uv; ignoring"
		_arg_python_version=""
	fi

	# Set up Python environment based on choice
	case ${PYTHON_CHOICE} in
		"active-venv")
			if [[ -z "${VIRTUAL_ENV:-}" ]]; then
				error "No active virtual environment detected!"
				error_exit "Please activate your virtual environment first and try again"
			fi
			log "Using active virtual environment: ${VIRTUAL_ENV}"
			INSTALLED_IN_VENV=0
			if [[ "${_arg_use_uv}" = "on" ]]; then
				PYTHON_INSTALL_CMD="uv pip install"
			else
				PYTHON_INSTALL_CMD="pip install"
			fi
			;;
		"system-python")
			log "Using system pathing"
			INSTALLED_IN_VENV=1
			# Check Python version to determine if --break-system-packages is needed (Python 3.11+)
			PYTHON_VERSION_MINOR=$(python3 -c "import sys; print(f'{sys.version_info.minor}')")
			if [[ "${_arg_use_uv}" = "on" ]]; then
				if [[ ${PYTHON_VERSION_MINOR} -gt 10 ]]; then
					PYTHON_INSTALL_CMD="uv pip install --system --break-system-packages"
				else
					PYTHON_INSTALL_CMD="uv pip install --system"
				fi
			else
				if [[ ${PYTHON_VERSION_MINOR} -gt 10 ]]; then
					PYTHON_INSTALL_CMD="pip install --break-system-packages"
				else
					PYTHON_INSTALL_CMD="pip install"
				fi
			fi
			;;
		"pipx")
			log "Using pipx for isolated package installation"
			# adding quotes around PIPX_ENSUREPATH_EXTRAS means they won't be
			# interpreted, which is exactly what we want them to be
			# shellcheck disable=2086
			pipx ensurepath ${PIPX_ENSUREPATH_EXTRAS}
			# Enable the pipx path in this shell session
			export PATH="${PATH}:${HOME}/.local/bin/"
			INSTALLED_IN_VENV=1
			PYTHON_INSTALL_CMD="pipx install ${PIPX_INSTALL_EXTRAS}"
			;;
		"new-venv"|*)
			log "Setting up new Python virtual environment"
			if [[ "${_arg_use_uv}" = "on" ]]; then
				# uv creates the venv (and provisions the interpreter when a
				# version is pinned), avoiding ensurepip and the system Python.
				# --seed installs pip into the venv: ttis_resolve_versions and
				# users' own workflows expect `pip` to exist there.
				if [[ -n "${_arg_python_version}" ]]; then
					uv venv --seed --allow-existing --python "${_arg_python_version}" "${_arg_new_venv_location}"
				else
					uv venv --seed --allow-existing "${_arg_new_venv_location}"
				fi
			else
				python3 -m venv "${_arg_new_venv_location}"
			fi
			# shellcheck disable=SC1091 # Must exist after previous command
			source "${_arg_new_venv_location}/bin/activate"
			INSTALLED_IN_VENV=0
			if [[ "${_arg_use_uv}" = "on" ]]; then
				PYTHON_INSTALL_CMD="uv pip install"
			else
				PYTHON_INSTALL_CMD="pip install"
			fi
			;;
	esac

	# PYTHON_ENV_LOCATION / PYTHON_ENV_PYTHON_VERSION are consumed by ttis_export,
	# which is inlined into install.sh at build time, so shellcheck -x on install.m4
	# can't see the use here.
	# shellcheck disable=SC2034
	case "${PYTHON_CHOICE}" in
		"new-venv"|"active-venv") PYTHON_ENV_METHOD="venv";   PYTHON_ENV_LOCATION="${VIRTUAL_ENV:-}" ;;
		"system-python")          PYTHON_ENV_METHOD="global"; PYTHON_ENV_LOCATION="" ;;
		"pipx")                   PYTHON_ENV_METHOD="pipx";   PYTHON_ENV_LOCATION="" ;;
	esac

	# Record the venv interpreter version (python3 is the venv after activation)
	# so it round-trips through ttis_export/import.
	# shellcheck disable=SC2034
	if [[ "${PYTHON_ENV_METHOD}" == "venv" ]]; then
		PYTHON_ENV_PYTHON_VERSION="$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")' 2>/dev/null || echo "")"
	else
		PYTHON_ENV_PYTHON_VERSION=""
	fi

}

# Function to check if a container runtime is installed
check_container_runtime_installed() {
	command -v docker &> /dev/null || command -v podman &> /dev/null
}

# Function to setup rootless Podman
setup_rootless_podman() {
	log "Configuring rootless Podman"
	# Add GUIDs/UIDs for rootless Podman
	# See https://github.com/containers/podman/blob/main/docs/tutorials/rootless_tutorial.md
	sudo usermod --add-subgids 10000-75535 "$(whoami)"
	sudo usermod --add-subuids 10000-75535 "$(whoami)"
}

# Install Metalium container
install_metalium_container() {
	log "Installing Metalium via container"

	# Create wrapper script directory
	mkdir -p "${_arg_metalium_container_script_dir}" || error_exit "Failed to create script directory"

	# Create wrapper script
	log "Creating wrapper script..."
	cat > "${_arg_metalium_container_script_dir}/${_arg_metalium_container_script_name}" << EOF
#!/bin/bash
# Wrapper script for tt-metalium using OCI container runtime

# Image configuration
METALIUM_IMAGE="${_arg_metalium_image_url}:${_arg_metalium_image_tag}"

# Run the command using container runtime

${CONTAINER_CLI} run --rm -it \\
  --privileged \\
  --log-driver none \\
  --volume=/dev/hugepages-1G:/dev/hugepages-1G \\
  --volume=\${HOME}:/home/user \\
  --device=/dev/tenstorrent:/dev/tenstorrent \\
  --workdir=/home/user \\
  --env=DISPLAY=\${DISPLAY} \\
  --env=HOME=/home/user \\
  --env=TERM=\${TERM:-xterm-256color} \\
  --network=host \\
  --security-opt label=disable \\
  --entrypoint /bin/bash \\
  \${METALIUM_IMAGE} "\$@"
EOF

	# Make the script executable
	chmod +x "${_arg_metalium_container_script_dir}/${_arg_metalium_container_script_name}" || error_exit "Failed to make script executable"

	# Check if the directory is in PATH
	if [[ ":${PATH}:" != *":${_arg_metalium_container_script_dir}:"* ]]; then
		warn "${_arg_metalium_container_script_dir} is not in your PATH."
		warn "A restart may fix this, or you may need to update your shell RC"
	fi

	# Pull the image
	if [[ "${_arg_pull_container_images}" == "on" ]]; then
		log "Pulling the tt-metalium image (this may take a while)..."
		# shellcheck disable=2086 # CONTAINER_PULL_PREFIX is empty or "sudo"; must word-split
		${CONTAINER_PULL_PREFIX} "${CONTAINER_CLI}" pull "${_arg_metalium_image_url}:${_arg_metalium_image_tag}" || error "Failed to pull image"
	else
		log "Skipping tt-metalium image pull (--no-pull-container-images); the ${_arg_metalium_container_script_name} wrapper will pull it on first run"
	fi

	log "Metalium installation completed"
	return 0
}

# Install Metalium "models" container
install_metalium_models_container() {
	log "Installing Metalium Models Container via OCI container runtime"
	local METALIUM_MODELS_SCRIPT_DIR="${HOME}/.local/bin"
	local METALIUM_MODELS_SCRIPT_NAME="tt-metalium-models"

	# Create wrapper script directory
	mkdir -p "${METALIUM_MODELS_SCRIPT_DIR}" || error_exit "Failed to create script directory"

	# Create wrapper script
	log "Creating wrapper script..."
	cat > "${METALIUM_MODELS_SCRIPT_DIR}/${METALIUM_MODELS_SCRIPT_NAME}" << EOF
#!/bin/bash
# Wrapper script for tt-metalium-models using OCI container runtime

echo "================================================================================"
echo "NOTE: This container tool for tt-metalium is meant to enable users to try out"
echo "      demos, and is not meant for production use. This container is liable to"
echo "      to change at anytime."
echo ""
echo "      For more information see https://github.com/tenstorrent/tt-metal/issues/25602"
echo "================================================================================"

# Image configuration
METALIUM_IMAGE="${METALIUM_MODELS_IMAGE_URL}:${METALIUM_MODELS_IMAGE_TAG}"

# Run the command using container runtime
#
# Explaining some changes:
#  removal of --volume=\${HOME}:/home/user \\: the user in the upstream monster
#  container is user, and we put the source code in that user's directory, so
#  this would override it
#
#  removal of --workdir=/home/user \\: not super needed, but it's nice for
#  people to just be in the source code, ready to go
#
#  addition of --entrypoint /bin/bash: The current upstream container needs to
#  override the entrypoint. Why not just corral users into /bin/bash?
${CONTAINER_CLI} run --rm -it \\
  --privileged \\
  --log-driver none \\
  --volume=/dev/hugepages-1G:/dev/hugepages-1G \\
  --device=/dev/tenstorrent:/dev/tenstorrent \\
  --env=DISPLAY=\${DISPLAY} \\
  --env=HOME=/home/user \\
  --env=TERM=\${TERM:-xterm-256color} \\
  --network=host \\
  --security-opt label=disable \\
  --entrypoint /bin/bash \\
  \${METALIUM_IMAGE} "\$@"
EOF

	# Make the script executable
	chmod +x "${METALIUM_MODELS_SCRIPT_DIR}/${METALIUM_MODELS_SCRIPT_NAME}" || error_exit "Failed to make script executable"

	# Check if the directory is in PATH
	if [[ ":${PATH}:" != *":${METALIUM_MODELS_SCRIPT_DIR}:"* ]]; then
		warn "${METALIUM_MODELS_SCRIPT_DIR} is not in your PATH."
		warn "A restart may fix this, or you may need to update your shell RC"
	fi

	# Pull the image
	if [[ "${_arg_pull_container_images}" == "on" ]]; then
		log "Pulling the tt-metalium-models image (this may take a while)..."
		# shellcheck disable=2086 # CONTAINER_PULL_PREFIX is empty or "sudo"; must word-split
		${CONTAINER_PULL_PREFIX} "${CONTAINER_CLI}" pull "${METALIUM_MODELS_IMAGE_URL}:${METALIUM_MODELS_IMAGE_TAG}" || error "Failed to pull image"
	else
		log "Skipping tt-metalium-models image pull (--no-pull-container-images); the ${METALIUM_MODELS_SCRIPT_NAME} wrapper will pull it on first run"
	fi

	log "Metalium Models installation completed"
	return 0
}

get_metalium_container_choice() {
	# In non-interactive mode, use the provided arguments
	if [[ "${_arg_mode_non_interactive}" = "on" ]]; then
		log "Non-interactive mode, using Metalium container installation preference: ${_arg_install_metalium_container}"
		log "Non-interactive mode, using Metalium Models installation preference: ${_arg_install_metalium_models_container}"
		return
	fi
	# Only ask if a container runtime is installed or will be installed
	if [[ "${_arg_install_container_runtime}" != "none" ]] || check_container_runtime_installed; then
		# Interactive mode - allow override
		log "Would you like to install the TT-Metalium slim container?"
		log "This container is appropriate if you only need to use TT-NN"
		if confirm "Install Metalium"; then
			_arg_install_metalium_container="on"
		else
			_arg_install_metalium_container="off"
		fi
	else
		# Container runtime won't be installed, so don't install Metalium
		_arg_install_metalium_container="off"
		warn "Container runtime is not and will not be installed, skipping Metalium container installation"
	fi
	# Only ask if a container runtime is installed or will be installed
	if [[ "${_arg_install_container_runtime}" != "none" ]] || check_container_runtime_installed; then
		# Interactive mode - allow override
		log "Would you like to install the TT-Metalium Model Demos container?"
		log "This container is best for users who need more TT-Metalium functionality, such as running prebuilt models, but it's large (8GB)"
		if confirm "Install Metalium Models"; then
			_arg_install_metalium_models_container="on"
		else
			_arg_install_metalium_models_container="off"
		fi
	else
		# Container runtime won't be installed, so don't install Metalium
		_arg_install_metalium_models_container="off"
		warn "Container runtime is not and will not be installed, skipping Metalium Models container installation"
	fi
}

# Install Forge container
install_forge_container() {
	log "Installing Forge via container"

	# Create wrapper script directory
	mkdir -p "${_arg_forge_container_script_dir}" || error_exit "Failed to create script directory"

	# Create wrapper script
	log "Creating wrapper script..."
	cat > "${_arg_forge_container_script_dir}/${_arg_forge_container_script_name}" << EOF
#!/bin/bash
# Wrapper script for tt-forge using OCI container runtime

# Image configuration
FORGE_IMAGE="${_arg_forge_image_url}:${_arg_forge_image_tag}"

# Run the command using container runtime

${CONTAINER_CLI} run --rm -it \\
  --privileged \\
  --log-driver none \\
  --volume=/dev/hugepages:/dev/hugepages \\
  --volume=/dev/hugepages-1G:/dev/hugepages-1G \\
  --volume=/lib/modules:/lib/modules \\
  --volume=\${HOME}:/home/user \\
  --device=/dev/tenstorrent:/dev/tenstorrent \\
  --workdir=/home/user \\
  --env=DISPLAY=\${DISPLAY} \\
  --env=HOME=/home/user \\
  --env=TERM=\${TERM:-xterm-256color} \\
  --network=host \\
  --security-opt label=disable \\
  --entrypoint /bin/bash \\
  \${FORGE_IMAGE} "\$@"
EOF

	# Make the script executable
	chmod +x "${_arg_forge_container_script_dir}/${_arg_forge_container_script_name}" || error_exit "Failed to make script executable"

	# Check if the directory is in PATH
	if [[ ":${PATH}:" != *":${_arg_forge_container_script_dir}:"* ]]; then
		warn "${_arg_forge_container_script_dir} is not in your PATH."
		warn "A restart may fix this, or you may need to update your shell RC"
	fi

	# Pull the image
	if [[ "${_arg_pull_container_images}" == "on" ]]; then
		log "Pulling the tt-forge image (this may take a while)..."
		# shellcheck disable=2086 # CONTAINER_PULL_PREFIX is empty or "sudo"; must word-split
		${CONTAINER_PULL_PREFIX} "${CONTAINER_CLI}" pull "${_arg_forge_image_url}:${_arg_forge_image_tag}" || error "Failed to pull image"
	else
		log "Skipping tt-forge image pull (--no-pull-container-images); the ${_arg_forge_container_script_name} wrapper will pull it on first run"
	fi

	log "Forge installation completed"
	return 0
}

get_forge_container_choice() {
	# In non-interactive mode, use the provided arguments
	if [[ "${_arg_mode_non_interactive}" = "on" ]]; then
		log "Non-interactive mode, using Forge container installation preference: ${_arg_install_forge_container}"
		return
	fi
	# Only ask if a container runtime is installed or will be installed
	if [[ "${_arg_install_container_runtime}" != "none" ]] || check_container_runtime_installed; then
		# Interactive mode - allow override
		log "Would you like to install the TT-Forge slim container?"
		if confirm "Install Forge"; then
			_arg_install_forge_container="on"
		else
			_arg_install_forge_container="off"
		fi
	else
		# Container runtime won't be installed, so don't install Forge
		_arg_install_forge_container="off"
		warn "Container runtime is not and will not be installed, skipping Forge container installation"
	fi
}

get_inference_server_choice() {
	# In non-interactive mode, use the provided argument
	if [[ "${_arg_mode_non_interactive}" = "on" ]]; then
		log "Non-interactive mode, using tt-inference-server installation preference: ${_arg_install_inference_server}"
		return
	fi

	# Interactive mode - allow override
	log "Would you like to install tt-inference-server?"
	log "This will clone the inference server repository to ~/.local/lib and create a wrapper script"
	if confirm "Install tt-inference-server"; then
		_arg_install_inference_server="on"
	else
		_arg_install_inference_server="off"
	fi
}

get_studio_choice() {
	# In non-interactive mode, use the provided argument
	if [[ "${_arg_mode_non_interactive}" = "on" ]]; then
		log "Non-interactive mode, using tt-studio installation preference: ${_arg_install_studio}"
		return
	fi

	# Interactive mode - allow override
	log "Would you like to install tt-studio?"
	log "This will clone the tt-studio repository to ~/.local/lib and create a wrapper script"
	if confirm "Install tt-studio"; then
		_arg_install_studio="on"
	else
		_arg_install_studio="off"
	fi
}

# Generic function to fetch latest version from any GitHub repository
# Usage: fetch_latest_version <repo> <prefix_to_remove>
# Returns: version string with prefix removed, or exits with error code
fetch_latest_version() {
	local repo="$1"
	local prefix_to_remove="${2:-}"

	if ! command -v jq &> /dev/null; then
		echo "Error: JQ is not installed!" >&2
		return 1  # jq not installed
	fi

	local response
	local response_headers
	local response_body
	local latest_version

	# Curl options
	# We always suppress connect headers (fixes issues with systems using proxies)
	# -D - dumps the headers to stdout
	curl_opts=(--suppress-connect-headers -D -)

	# SC is worried this might not exist, but argbash guarantees it will
    # shellcheck disable=SC2154
	if [[ "${_arg_verbose}" = "on" ]]; then
		curl_opts+=(-v)
	else
		curl_opts+=(-s -S)
	fi

	if [[ -n "${_arg_github_token}" ]]; then
		curl_opts+=(-H "Authorization: token ${_arg_github_token}")
	fi

	response=$(curl "${curl_opts[@]}" \
		https://api.github.com/repos/"${repo}"/releases/latest)

	# Split at the first blank line
	response_headers=$(echo "${response}" | sed '/^\r*$/,$d')
	response_body=$(echo "${response}" | sed '1,/^\r*$/d')

	if [[ "${_arg_verbose}" = "on" ]]; then
		echo "=== GitHub API Response Headers ===" >&2
		echo "${response_headers}" >&2
		echo "=== GitHub API Response Body ===" >&2
		echo "${response_body}" >&2
		echo "===================================" >&2
	fi

	# Check for GitHub API rate limit
	if echo "${response_headers}" | grep -qi "x-ratelimit-remaining: 0"; then
		echo "Error: GitHub API Rate Limit exceeded" >&2
		return 2  # GitHub API rate limit exceeded
	fi

	# Check if response body is valid JSON
	if ! echo "${response_body}" | jq . >/dev/null 2>&1; then
		echo "Error: Got invalid JSON from GitHub API" >&2
		return 3  # Invalid JSON response
	fi

	latest_version=$(echo "${response_body}" | jq -r '.tag_name' 2>/dev/null)

	# Check if we got a valid tag_name
	if [[ -z "${latest_version}" || "${latest_version}" == "null" ]]; then
		echo "Error: No tag name found in API response" >&2
		return 4  # No tag_name found
	fi

	# Remove prefix if specified
	if [[ -n "${prefix_to_remove}" ]]; then
		echo "${latest_version#"${prefix_to_remove}"}"
	else
		echo "${latest_version}"
	fi

	return 0
}

tt_apt_suite () {
	# Map the host codename (VERSION_CODENAME, set by detect_distro) to a suite
	# the Tenstorrent apt repo is known to serve (ubuntu: jammy, noble; debian:
	# trixie). Other codenames (e.g. Ubuntu 26.04 "resolute", #128, or the
	# codename of a derivative) fall back to the newest known suite. The repo
	# serves the codenames of real releases, but answers 404 for a codename it
	# does not know (for example a derivative's), which would be a dead apt source.
	# ponytail: hardcoded suite lists; refresh when the repo adds suites.
	local suite="${VERSION_CODENAME:-}"
	case "${1}:${suite}" in
		ubuntu:jammy|ubuntu:noble|debian:trixie)
			echo "${suite}" ;;
		ubuntu:*)
			# stderr, not warn(): stdout would pollute the command substitution
			echo "[WARNING] The Tenstorrent apt repo has no '${suite}' suite, using 'noble'" >&2
			echo "noble" ;;
		debian:*)
			echo "[WARNING] The Tenstorrent apt repo has no '${suite}' suite, using 'trixie'" >&2
			echo "trixie" ;;
		*)
			echo "${suite}" ;;
	esac
}

# Print the Tenstorrent package source for this host: an apt source line
# (ubuntu, debian) or a dnf .repo file (fedora, rhel, centos). Packages that are
# published for any distro show up in every distro and version of the repo.
tt_pkg_source () {
	local rpm_path
	case "${DISTRO_ID}" in
		ubuntu|debian)
			echo "deb [signed-by=${TT_APT_KEYRING}] ${TT_PKG_REPO_URL}/deb/${DISTRO_ID} $( tt_apt_suite "${DISTRO_ID}" ) main"
			return 0
			;;
		fedora) rpm_path="fedora/${VERSION_ID}" ;;
		rhel|centos) rpm_path="el/${VERSION_ID%%.*}" ;;
		*) return 1 ;;
	esac
	cat << EOF
[tenstorrent]
name=Tenstorrent
baseurl=${TT_PKG_REPO_URL}/rpm/${rpm_path}/\$basearch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=${TT_PKG_KEY_URL}

[tenstorrent-noarch]
name=Tenstorrent (noarch)
baseurl=${TT_PKG_REPO_URL}/rpm/${rpm_path}/noarch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=${TT_PKG_KEY_URL}
EOF
}

# Print why ${1} cannot be used as a package source URL, or nothing if it can.
# The base URL is written into apt and dnf files and the key URL into dnf files,
# so a # is refused in both: it would cut the written line or the download URL.
tt_url_problem () {
	local bad_chars='[[:space:][:cntrl:]]'
	if [[ -z "${1}" ]]; then
		echo "it is empty"
	elif [[ "${1}" =~ ${bad_chars} ]]; then
		echo "it has whitespace or control characters"
	elif [[ "${1}" == *"#"* ]]; then
		echo "it has a # character (apt and dnf read # as the start of a comment, and curl drops it)"
	elif [[ "${1}" != https://?* && "${1}" != http://?* ]]; then
		echo "it does not start with https:// or http://"
	fi
}

# Check the package source values before anything is changed. Fail with a clear
# message when an override is not a usable URL or when the key URL is missing.
tt_check_pkg_source () {
	local problem
	problem=$( tt_url_problem "${TT_PKG_REPO_URL}" )
	[[ -z "${TT_PKG_REPO_URL}" ]] && problem="it is empty after the trailing / is removed"
	if [[ -n "${problem}" ]]; then
		error "TT_INSTALLER_REPO_BASE_URL cannot be used: ${problem}. Value: $( printf '%q' "${TT_INSTALLER_REPO_BASE_URL:-}" )"
		return 1
	fi
	if [[ -z "${TT_PKG_KEY_URL}" ]]; then
		error "TT_INSTALLER_REPO_BASE_URL is set to ${TT_PKG_REPO_URL}, but TT_INSTALLER_REPO_KEY_URL is not set. The signing key URL cannot be derived from a non-default base URL: set TT_INSTALLER_REPO_KEY_URL too."
		return 1
	fi
	problem=$( tt_url_problem "${TT_PKG_KEY_URL}" )
	if [[ -n "${problem}" ]]; then
		error "TT_INSTALLER_REPO_KEY_URL cannot be used: ${problem}. Value: $( printf '%q' "${TT_PKG_KEY_URL}" )"
		return 1
	fi
	if [[ "${TT_PKG_REPO_URL}" != "${TT_PKG_DEFAULT_REPO_URL}" || "${TT_PKG_KEY_URL}" != "${TT_PKG_DEFAULT_KEY_URL}" ]]; then
		warn "Using package repository ${TT_PKG_REPO_URL} with signing key ${TT_PKG_KEY_URL} (set by TT_INSTALLER_REPO_BASE_URL / TT_INSTALLER_REPO_KEY_URL)"
	fi
	if [[ "${TT_PKG_KEY_URL}" = http://* ]]; then
		warn "TT_INSTALLER_REPO_KEY_URL uses http://, so the signing key is not protected in transit. Anyone on the network path can replace the key, and then also the packages. Use https:// unless this is a trusted local mirror."
	fi
	if [[ "${TT_PKG_REPO_URL}" = http://* ]]; then
		warn "TT_INSTALLER_REPO_BASE_URL uses http://, so the packages are not protected in transit. Only the signature check with the signing key protects them."
	fi
}

# True when file ${1} is a non-empty ASCII-armored OpenPGP public key, so an
# empty body or an HTML error page served with HTTP 200 is not installed as a key.
tt_key_file_ok () {
	[[ -s "${1}" ]] && grep -q -- "-----BEGIN PGP PUBLIC KEY BLOCK-----" "${1}"
}

# awk functions shared by the source file parsers below.
# has_host(s, h): s has a URI whose host is h. The host is the part after
#   "://" up to the next "/", blank or the end, without "user[:pass]@" before it
#   and without ":port" after it. "https://mirror/h/..." and
#   "https://h.other.example/" do not match.
# is_off(v, repo): value v turns an entry off. apt (Enabled:) reads no, false,
#   off, 0, disable and without as false; dnf (enabled=) reads 0, no, false, off.
# values(v, repo): split a URI field into the array vals, return the count.
#   deb822 separates values with blanks, dnf with blanks or commas.
readonly TT_AWK_LIB='
function has_host(s, h,   p, a, e) {
	s = tolower(s); h = tolower(h)
	while ((p = index(s, "://")) > 0) {
		s = substr(s, p + 3)
		a = s
		if ((e = match(a, "[/ \t]")) > 0) a = substr(a, 1, e - 1)
		sub(/^.*@/, "", a)
		sub(/:[0-9]*$/, "", a)
		if (a == h) return 1
	}
	return 0
}
function is_off(v, repo) {
	v = tolower(v); gsub(/^[ \t]+|[ \t\r]+$/, "", v)
	if (v == "no" || v == "false" || v == "off" || v == "0") return 1
	return !repo && (v == "disable" || v == "without")
}
function values(v, repo) {
	if (repo) gsub(/,/, " ", v)
	return split(v, vals, " ")
}
'

# Print each apt source file (from the files given after the URL) that has an
# active entry for the URL: a one-line "deb" entry that is not commented out
# (a trailing "# comment" does not count), or a deb822 stanza of type "deb"
# whose URIs field has the URL and that is not turned off with "Enabled:".
# With --with-src, "deb-src" entries count too. A file that cannot be read is
# skipped without a message (the output is a list of files); see
# tt_unreadable_files and migrate_legacy_tt_repos for those.
# Usage: tt_active_apt_sources [--with-src] <url> <file>...
tt_active_apt_sources () {
	local src=0 url file
	if [[ "${1}" = "--with-src" ]]; then
		src=1
		shift
	fi
	url="${1}"
	shift
	for file in "$@"; do
		[[ -f "${file}" && -r "${file}" ]] || continue
		case "${file}" in
			*.sources)
				awk -v u="${url}" -v src="${src}" "${TT_AWK_LIB}"'
					BEGIN { RS = "" }
					{
						n = split($0, line, "\n"); uri = 0; off = 0; typ = 0; field = ""
						for (i = 1; i <= n; i++) {
							if (line[i] ~ /^#/) continue
							v = line[i]
							if (v !~ /^[ \t]/) {
								field = tolower(v); sub(/[ \t]*:.*/, "", field); sub(/^[^:]*:/, "", v)
							}
							if (field == "uris" && index(v, u)) uri = 1
							if (field == "enabled" && is_off(v, 0)) off = 1
							if (field == "types" && (v ~ /(^|[ \t])deb([ \t]|$)/ || (src && v ~ /(^|[ \t])deb-src([ \t]|$)/))) typ = 1
						}
						if (uri && typ && !off) found = 1
					}
					END { exit !found }' "${file}" && echo "${file}"
				;;
			*)
				awk -v u="${url}" -v src="${src}" '
					{ l = $0; sub(/#.*/, "", l); n = split(l, f, " ") }
					n && (f[1] == "deb" || (src && f[1] == "deb-src")) && index(l, u) { found = 1 }
					END { exit !found }' "${file}" && echo "${file}"
				;;
		esac
	done
	return 0
}

# Print the state of a deb822 .sources file or a dnf .repo file ${1} for host
# ${2}: "legacy" when all its active entries use only the host, "mixed" when an
# active entry uses the host and another address (an entry can have several
# URIs) or when active entries use the host and other hosts, "none" otherwise.
# An entry is a deb822 stanza or a .repo section. It is active unless its
# "Enabled:" / "enabled=" value is false (see is_off). Comment lines never
# count. A line that starts with a blank continues the field before it.
tt_repo_file_state () {
	local repo=0
	[[ "${1}" = *.repo ]] && repo=1
	awk -v h="${2}" -v repo="${repo}" "${TT_AWK_LIB}"'
		function end_entry() {
			if (url && !off) { if (hit && miss) mix = 1; else if (hit) legacy = 1; else other = 1 }
			url = 0; hit = 0; miss = 0; off = 0; field = ""
		}
		function add_values(v,   k, n) {
			n = values(v, repo)
			for (k = 1; k <= n; k++) { url = 1; if (has_host(vals[k], h)) hit = 1; else miss = 1 }
		}
		{ t = $0; sub(/^[ \t]+/, "", t) }
		# sprintf("%c", 91) is an opening bracket. A literal one here would unbalance argbash (m4) quoting.
		repo && substr(t, 1, 1) == sprintf("%c", 91) { end_entry(); next }
		t == "" { if (!repo) end_entry(); next }
		t ~ /^#/ || (repo && t ~ /^;/) { next }
		/^[ \t]/ { if (field == "url") add_values(t); next }
		{
			k = tolower(t); v = t
			if (repo) { sub(/[ \t]*=.*/, "", k); sub(/^[^=]*=/, "", v) }
			else { sub(/[ \t]*:.*/, "", k); sub(/^[^:]*:/, "", v) }
			field = (k == "uris" || (repo && (k == "baseurl" || k == "mirrorlist" || k == "metalink"))) ? "url" : k
			if (field == "url") add_values(v)
			if (k == "enabled" && is_off(v, repo)) off = 1
		}
		END { end_entry(); print (mix || (legacy && other)) ? "mixed" : (legacy ? "legacy" : "none") }
	' "${1}"
}

# Print apt one-line source file ${1} with each active deb / deb-src entry for
# host ${2} commented out. Other lines, and the host in a trailing comment or
# in a path, are left as they are.
tt_comment_legacy_lines () {
	awk -v h="${2}" "${TT_AWK_LIB}"'
		{ l = $0; sub(/#.*/, "", l); n = split(l, f, " ") }
		n && (f[1] == "deb" || f[1] == "deb-src") && has_host(l, h) { print "# tt-installer: " h " is replaced: " $0; next }
		{ print }
	' "${1}"
}

# Print a backup name for file ${1} that does not exist yet: ${1}.bak, then
# ${1}.1.bak, ${1}.2.bak, ... A name that ends in .bak is ignored by apt
# (Dir::Ignore-Files-Silently) and by dnf (only *.repo is read).
tt_backup_name () {
	local name="${1}.bak" n=0
	while [[ -e "${name}" || -L "${name}" ]]; do
		n=$(( n + 1 ))
		name="${1}.${n}.bak"
	done
	echo "${name}"
}

# Print each file of ${@} that exists but cannot be read by this user.
tt_unreadable_files () {
	local file
	for file in "$@"; do
		[[ -f "${file}" && ! -r "${file}" ]] && echo "${file}"
	done
	return 0
}

# Warn that source file ${1} could not be read, so it was not checked. ${2} is
# the tool that can fail because of it. The file is not read with sudo: the
# installer only changes files it can check.
tt_warn_unreadable () {
	warn "Cannot read ${1} as user $( id -un ), so the installer did not check it for ppa.tenstorrent.com or Tenstorrent entries and did not change it. If it has an active ppa.tenstorrent.com entry, ${2} can fail: turn that entry off by hand."
}

# Turn off package sources, other than the installer's own files, that still
# use ppa.tenstorrent.com (for example entries added by hand from old docs), so
# they cannot break "apt-get update" or shadow the new repo. Active one-line apt
# entries are commented out; a deb822 .sources or dnf .repo file whose active
# entries all use only the old site is moved aside. Each changed file keeps a
# backup that is never overwritten (tt_backup_name). Entries that are already
# commented out or disabled are left alone, so a second run changes nothing.
# Not changed, only reported: a .sources or .repo file that mixes the old site
# with other addresses, and a .list file that is a symbolic link (the installer
# does not edit a link target, which can live anywhere and be shared).
# The idea and the file handling come from tenstorrent/tt-installer#192.
# $1: optional filesystem root prefix (tests)
migrate_legacy_tt_repos () {
	local root="${1:-}" file backup tool tmp
	local legacy="ppa.tenstorrent.com"

	tmp=$( mktemp "${WORKDIR}/tt-sources.XXXXXX" )
	for file in "${root}/etc/apt/sources.list" "${root}"/etc/apt/sources.list.d/*.list; do
		[[ -f "${file}" && "${file}" != "${root}/etc/apt/sources.list.d/tenstorrent.list" ]] || continue
		if [[ ! -r "${file}" ]]; then
			tt_warn_unreadable "${file}" "apt-get update"
			continue
		fi
		tt_comment_legacy_lines "${file}" "${legacy}" > "${tmp}"
		# Not cmp: it is not installed on minimal hosts (no diffutils). Only
		# lines get a prefix, so a lost trailing newline cannot hide a change.
		[[ "$( < "${tmp}" )" = "$( < "${file}" )" ]] && continue
		if [[ -L "${file}" ]]; then
			warn "${file} is a symbolic link and has active ppa.tenstorrent.com entries. The installer does not edit link targets, so it did not change it. apt-get update can fail while those entries stay active: comment them out by hand in $( readlink -f "${file}" )."
			continue
		fi
		backup=$( tt_backup_name "${file}" )
		sudo cp -p "${file}" "${backup}"
		# tee keeps the owner and mode of the file; only the write needs sudo.
		# shellcheck disable=SC2024
		sudo tee "${file}" < "${tmp}" > /dev/null
		warn "Turned off the ppa.tenstorrent.com entries in ${file} (backup: ${backup})"
	done
	rm -f "${tmp}"

	for file in "${root}"/etc/apt/sources.list.d/*.sources "${root}"/etc/yum.repos.d/*.repo; do
		[[ -f "${file}" && "${file}" != "${root}/etc/yum.repos.d/tenstorrent.repo" ]] || continue
		tool="apt-get update"
		[[ "${file}" = *.repo ]] && tool="dnf"
		if [[ ! -r "${file}" ]]; then
			tt_warn_unreadable "${file}" "${tool}"
			continue
		fi
		case "$( tt_repo_file_state "${file}" "${legacy}" )" in
			legacy)
				backup=$( tt_backup_name "${file}" )
				sudo mv "${file}" "${backup}"
				warn "Turned off ${file}, which used ppa.tenstorrent.com (moved to ${backup})"
				;;
			mixed)
				warn "${file} has active entries for ppa.tenstorrent.com and for other repositories, so the installer did not change it. ${tool} can fail while the ppa.tenstorrent.com entry stays active. Remove the ppa.tenstorrent.com address from ${file} by hand, or turn its entry off ('Enabled: no' in a .sources stanza, 'enabled=0' in a .repo section)."
				;;
		esac
	done
	return 0
}

# Set up the Tenstorrent package repository. The signing key is downloaded and
# checked first: if it is bad, the installer stops and no file is changed. Only
# then are old ppa.tenstorrent.com sources turned off and the new source written.
# $1: optional filesystem root prefix (tests)
install_tt_repos () {
	local root="${1:-}"
	log "Installing TT repositories to your distribution package manager"
	local apt_d="${root}/etc/apt/sources.list.d"
	local apt_sources=("${root}/etc/apt/sources.list" "${apt_d}"/*.list "${apt_d}"/*.sources)
	local apt_list="${apt_d}/tenstorrent.list"
	local key_tmp=""
	local legacy_list="off"
	local other_sources="" key_users
	case "${DISTRO_ID}" in
		"ubuntu"|"debian")
			# The listing replaces the ppa.tenstorrent.com listing that older
			# installers wrote to the same file.
			if grep -qs "ppa.tenstorrent.com" "${apt_list}"; then
				legacy_list="on"
			fi
			# If another file already has this repo (for example from Cloudsmith's
			# setup.deb.sh), use that file: apt refuses two sources for one URL
			# that name different signed-by keys. Its key is not downloaded.
			other_sources=$( tt_active_apt_sources "${TT_PKG_REPO_URL}/deb" "${apt_sources[@]}" | grep -vxF "${apt_list}" || true )
			;;
		"fedora"|"rhel"|"centos")
			if [[ "${DISTRO_ID}" != "fedora" ]]; then
				warn "RHEL and CentOS are not officially supported. Using the Enterprise Linux (el) repos."
			fi
			;;
		*)
			error_exit "Unsupported distro: ${DISTRO_ID}"
			;;
	esac

	# Download the key to a temp file and check it before any file changes, so
	# a bad download (an empty body or an error page with HTTP 200) never
	# replaces a working key or source. dnf fetches the key from gpgkey itself,
	# but the check also runs there, so a bad key changes nothing on dnf either.
	# Use curl, not wget: when wget's stdin is a tty and the terminal's
	# foreground process group shifts mid-download, it assumes it was
	# backgrounded and dumps its output to ./wget-log.
	if [[ -z "${other_sources}" ]]; then
		key_tmp=$( mktemp "${WORKDIR}/tenstorrent-key.XXXXXX" )
		if ! curl -fsSL -o "${key_tmp}" --url "${TT_PKG_KEY_URL}" || ! tt_key_file_ok "${key_tmp}"; then
			rm -f "${key_tmp}"
			error_exit "Could not download a valid signing key from ${TT_PKG_KEY_URL}. No package source or key file was changed."
		fi
	fi

	migrate_legacy_tt_repos "${root}"

	case "${DISTRO_ID}" in
		"ubuntu"|"debian")
			if [[ -n "${other_sources}" ]]; then
				log "The Tenstorrent package repository is already set up in: ${other_sources//$'\n'/ }"
				sudo rm -f "${apt_list}"
			else
				sudo mkdir -p "${root}/etc/apt/keyrings"; sudo chmod 755 "${root}/etc/apt/keyrings"
				sudo install -m 644 "${key_tmp}" "${root}${TT_APT_KEYRING}"
				tt_pkg_source | sudo tee "${apt_list}" > /dev/null
			fi

			# Remove the old listing's key only when that listing was ours and no
			# active apt source still uses the key. A source file that cannot be
			# read might use it, so the key is kept then.
			key_users=$( tt_active_apt_sources --with-src "${TT_LEGACY_APT_KEYRING}" "${apt_sources[@]}"
				grep -ls "${TT_LEGACY_APT_KEYRING}" "${apt_d}"/*.sources || true
				tt_unreadable_files "${root}/etc/apt/sources.list" "${apt_d}"/*.list "${apt_d}"/*.sources || true )
			if [[ "${legacy_list}" = "on" && -f "${root}${TT_LEGACY_APT_KEYRING}" && -z "${key_users}" ]]; then
				log "Removing the unused ppa.tenstorrent.com key ${root}${TT_LEGACY_APT_KEYRING}"
				sudo rm -f "${root}${TT_LEGACY_APT_KEYRING}"
			fi

			apt_get update
			;;
		"fedora"|"rhel"|"centos")
			# This replaces the ppa.tenstorrent.com repo that older installers wrote to the same file.
			tt_pkg_source | sudo tee "${root}/etc/yum.repos.d/tenstorrent.repo" > /dev/null
			;;
	esac
	rm -f "${key_tmp}"
}

install_inference_server () {
	log "Installing tt-inference-server"
	local INFERENCE_SERVER_LIB_DIR="${HOME}/.local/lib"
	local INFERENCE_SERVER_BIN_DIR="${HOME}/.local/bin"
	local INFERENCE_SERVER_SCRIPT_NAME="tt-inference-server"
	local INFERENCE_SERVER_REPO_URL="https://github.com/tenstorrent/tt-inference-server.git"

	# Create directories
	mkdir -p "${INFERENCE_SERVER_LIB_DIR}" || error_exit "Failed to create library directory"
	mkdir -p "${INFERENCE_SERVER_BIN_DIR}" || error_exit "Failed to create bin directory"

	# Clone the repository
	log "Cloning tt-inference-server repository..."
	if [[ -d "${INFERENCE_SERVER_LIB_DIR}/tt-inference-server" ]]; then
		warn "tt-inference-server directory already exists at ${INFERENCE_SERVER_LIB_DIR}/tt-inference-server"
		warn "Skipping clone, will create wrapper script only"
	else
		git clone "${INFERENCE_SERVER_REPO_URL}" "${INFERENCE_SERVER_LIB_DIR}/tt-inference-server" || error_exit "Failed to clone tt-inference-server"
	fi

	# Create wrapper script
	log "Creating wrapper script..."
	cat > "${INFERENCE_SERVER_BIN_DIR}/${INFERENCE_SERVER_SCRIPT_NAME}" << 'EOF'
#!/bin/bash

cd ${HOME}/.local/lib/tt-inference-server
python ${HOME}/.local/lib/tt-inference-server/run.py "$@"
EOF

	# Make the script executable
	chmod +x "${INFERENCE_SERVER_BIN_DIR}/${INFERENCE_SERVER_SCRIPT_NAME}" || error_exit "Failed to make script executable"

	# Check if the directory is in PATH
	if [[ ":${PATH}:" != *":${INFERENCE_SERVER_BIN_DIR}:"* ]]; then
		warn "${INFERENCE_SERVER_BIN_DIR} is not in your PATH."
		warn "A restart may fix this, or you may need to update your shell RC"
	fi

	log "tt-inference-server installation completed"
	return 0
}

install_studio () {
	log "Installing tt-studio"
	local STUDIO_LIB_DIR="${HOME}/.local/lib"
	local STUDIO_BIN_DIR="${HOME}/.local/bin"
	local STUDIO_SCRIPT_NAME="tt-studio"
	local STUDIO_REPO_URL="https://github.com/tenstorrent/tt-studio.git"

	# Create directories
	mkdir -p "${STUDIO_LIB_DIR}" || error_exit "Failed to create library directory"
	mkdir -p "${STUDIO_BIN_DIR}" || error_exit "Failed to create bin directory"

	# Clone the repository
	log "Cloning tt-studio repository..."
	if [[ -d "${STUDIO_LIB_DIR}/tt-studio" ]]; then
		warn "tt-studio directory already exists at ${STUDIO_LIB_DIR}/tt-studio"
		warn "Skipping clone, will create wrapper script only"
	else
		git clone "${STUDIO_REPO_URL}" "${STUDIO_LIB_DIR}/tt-studio" || error_exit "Failed to clone tt-studio"
	fi

	# Create wrapper script
	log "Creating wrapper script..."
	cat > "${STUDIO_BIN_DIR}/${STUDIO_SCRIPT_NAME}" << 'EOF'
#!/bin/bash

cd "${HOME}/.local/lib/tt-studio"
python "${HOME}/.local/lib/tt-studio/run.py" "$@"
EOF

	# Make the script executable
	chmod +x "${STUDIO_BIN_DIR}/${STUDIO_SCRIPT_NAME}" || error_exit "Failed to make script executable"

	# Check if the directory is in PATH
	if [[ ":${PATH}:" != *":${STUDIO_BIN_DIR}:"* ]]; then
		warn "${STUDIO_BIN_DIR} is not in your PATH."
		warn "A restart may fix this, or you may need to update your shell RC"
	fi

	log "tt-studio installation completed"
	return 0
}

# Install Podman and podman-docker shim
install_podman() {
	log "Installing Podman and podman-docker shim"
	case "${PKG_MANAGER}" in
		"apt-get")
			apt_get install -y podman podman-docker
			;;
		"dnf")
			sudo dnf install -y podman podman-docker podman-compose
			;;
		*)
			error_exit "Unsupported package manager: ${PKG_MANAGER}"
			;;
	esac
}

# Install Docker using the official Docker installation script
install_docker() {
	log "Installing Docker"
	cd "${WORKDIR}"

	# Download Docker installation script
	curl -fsSL https://get.docker.com -o get-docker.sh
	verify_download "get-docker.sh"

	# Run the Docker installation script
	sudo sh get-docker.sh

	# Add current user to docker group
	sudo usermod -aG docker "$(whoami)"

	sudo systemctl start docker

	log "Docker installation completed. You may need to log out and back in for group membership to take effect."
}

# Main installation script
# ---- QuietBox 2 preinstaller ISO <= v1.2.0 repairs ----
# Those ISOs have two defects that together break the desktop: they leave
# Ubuntu's release-upgrade prompt on, and their welcome-video user unit
# (tt-hello-world.service) activates graphical-session.target ahead of GNOME,
# which gnome-session on Ubuntu 26.04 refuses to start under. ISO v1.2.1 fixes
# both for new installs; these functions repair units already in the field.
# Detection is file tests only (no sudo, D-Bus or network), and nothing is
# touched on a machine that was not installed from such an ISO.

# Test hook: prefix for the system files below. Empty on a real system.
QB2_FIX_ROOT="${TT_QB2_FIX_ROOT:-}"
readonly QB2_HELLO_WORLD_UNIT="tt-hello-world.service"
readonly QB2_HELLO_WORLD_UNIT_PATH="/etc/systemd/user/${QB2_HELLO_WORLD_UNIT}"
readonly QB2_RELEASE_UPGRADES_PATH="/etc/update-manager/release-upgrades"

# Gate: this system was installed from a preinstaller ISO <= v1.2.0. Only the
# ISO creates this unit file, and the Wants= line was removed in v1.2.1.
qb2_legacy_iso_install() {
	local unit="${QB2_FIX_ROOT}${QB2_HELLO_WORLD_UNIT_PATH}"
	[[ -f "${unit}" && ! -L "${unit}" ]] || return 1
	grep -qx 'ExecStart=/usr/local/bin/tt-hello-world.sh' "${unit}" || return 1
	grep -qx 'Wants=graphical-session.target' "${unit}" || return 1
}

# The welcome video is still wired to start early for the current user: the
# ISO's hand-made default.target.wants link exists and the unit is not masked.
qb2_hello_world_fix_needed() {
	local cfg="${XDG_CONFIG_HOME:-${HOME}/.config}/systemd/user"
	local link="${cfg}/default.target.wants/${QB2_HELLO_WORLD_UNIT}"
	local mask="${cfg}/${QB2_HELLO_WORLD_UNIT}"

	qb2_legacy_iso_install || return 1
	[[ "$(id -u)" -ne 0 ]] || return 1
	[[ -L "${link}" ]] || return 1
	[[ "$(readlink "${link}")" = "${QB2_HELLO_WORLD_UNIT_PATH}" ]] || return 1
	if [[ -L "${mask}" && "$(readlink "${mask}")" = "/dev/null" ]]; then
		return 1
	fi
	return 0
}

# The release-upgrade prompt is not yet turned off. A missing file or a
# missing Prompt= line counts as needed.
qb2_upgrade_prompt_fix_needed() {
	local conf="${QB2_FIX_ROOT}${QB2_RELEASE_UPGRADES_PATH}"
	qb2_legacy_iso_install || return 1
	! grep -qx 'Prompt=never' "${conf}" 2>/dev/null
}

# File-only equivalent of `systemctl --user disable` + `mask`, for when there
# is no user bus (cloud-init, sudo -u). Removes only the one named link.
qb2_hello_world_fix_files() {
	local cfg="${XDG_CONFIG_HOME:-${HOME}/.config}/systemd/user"
	local mask="${cfg}/${QB2_HELLO_WORLD_UNIT}"
	rm -f -- "${cfg}/default.target.wants/${QB2_HELLO_WORLD_UNIT}" || return 1
	# Like `systemctl mask`, do not replace a unit file the user put there.
	if [[ -L "${mask}" || ! -e "${mask}" ]]; then
		ln -sfn /dev/null "${mask}" || return 1
	fi
}

# Set Prompt=never in release-upgrades file ${1}, as ISO v1.2.1 does at
# install time. Remaining arguments are a command prefix (sudo on a real
# system, nothing in tests).
qb2_write_upgrade_prompt() {
	local conf="$1"
	shift
	local -a run=("$@")
	if grep -q '^Prompt=' "${conf}" 2>/dev/null; then
		"${run[@]+"${run[@]}"}" sed -i 's/^Prompt=.*/Prompt=never/' "${conf}"
	else
		"${run[@]+"${run[@]}"}" mkdir -p "$(dirname "${conf}")" || return 1
		printf '%s\n' '[DEFAULT]' 'Prompt=never' | "${run[@]+"${run[@]}"}" tee "${conf}" > /dev/null
	fi
}

# Dry-run plan lines: name each repair that a real run would apply. Prints
# nothing on a system that needs neither.
render_qb2_fix_plan() {
	if qb2_hello_world_fix_needed; then
		echo "QuietBox 2 ISO repair: suppressed (disable and mask ${QB2_HELLO_WORLD_UNIT})"
	fi
	if qb2_upgrade_prompt_fix_needed; then
		echo "QuietBox 2 ISO repair: suppressed (set Prompt=never in ${QB2_RELEASE_UPGRADES_PATH})"
	fi
}

# Disable and mask the welcome video for the current user. Needs no sudo.
# Never fatal: a failure here must not abort an otherwise good install.
apply_qb2_hello_world_fix() {
	qb2_hello_world_fix_needed || return 0

	log "This QuietBox was set up from an installer ISO (v1.2.0 or earlier) whose welcome video (${QB2_HELLO_WORLD_UNIT}) breaks the desktop login after an upgrade to Ubuntu 26.04."
	log "Disabling and masking the welcome video for user $(id -un)"
	if ! { systemctl --user disable "${QB2_HELLO_WORLD_UNIT}" && systemctl --user mask "${QB2_HELLO_WORLD_UNIT}"; }; then
		# No user bus, most likely: get the same result with plain files.
		qb2_hello_world_fix_files || true
	fi

	if qb2_hello_world_fix_needed; then
		warn "Could not disable the welcome video. To do it by hand, run:"
		warn "  systemctl --user disable ${QB2_HELLO_WORLD_UNIT}"
		warn "  systemctl --user mask ${QB2_HELLO_WORLD_UNIT}"
		return 0
	fi
	log "The welcome video is now off. If the screen currently goes blank after login, reboot to get the desktop back."
}

# Turn off Ubuntu's release-upgrade prompt. Needs sudo. Never fatal.
apply_qb2_upgrade_prompt_fix() {
	local conf="${QB2_FIX_ROOT}${QB2_RELEASE_UPGRADES_PATH}"
	qb2_upgrade_prompt_fix_needed || return 0

	log "Turning off Ubuntu release-upgrade prompts: the Tenstorrent stack on this QuietBox is validated on Ubuntu 24.04 only."
	log "Setting Prompt=never in ${conf}. To be offered upgrades again, set Prompt=lts there; note that tt-installer sets it back to never each time it runs on this system."
	qb2_write_upgrade_prompt "${conf}" sudo || true

	if qb2_upgrade_prompt_fix_needed; then
		warn "Could not turn off release-upgrade prompts. To do it by hand, run:"
		warn "  sudo sed -i 's/^Prompt=.*/Prompt=never/' ${conf}"
	fi
}

main() {
	echo -e "${LOGO}"
	echo # newline
	INSTALLER_VERSION="__INSTALLER_DEVELOPMENT_BUILD__" # Set to semver at release time by GitHub Actions
	log "Welcome to tenstorrent!"
	log "This is tt-installer version ${INSTALLER_VERSION}"
	log "Log is at ${LOG_FILE}"

	log "This script will install drivers and tooling and properly configure your tenstorrent hardware."

	if [[ -n "${_arg_export_schema:-}" ]]; then
		warn "--export-schema is a developer/CI feature for capturing installer state; it is not needed for a normal install."
	fi

	normalize_options || return 1
	tt_check_pkg_source || return 1

	# Resolve state file paths to absolute now, before any cd changes the working directory.
	if [[ -n "${_arg_export_schema:-}" && "${_arg_export_schema}" != /* ]]; then
		_arg_export_schema="$(pwd)/${_arg_export_schema}"
	fi
	# --versions may be a literal channel ('release'/'rolling') or a path to a .ttis file.
	if [[ "${_arg_versions}" != "release" && "${_arg_versions}" != "rolling" && "${_arg_versions}" != /* ]]; then
		_arg_versions="$(pwd)/${_arg_versions}"
	fi

	# Detect distro early so PKG_MANAGER is set before ttis_import needs it.
	detect_distro
	resolve_base_packages

	# Version arguments given on the command line take precedence over versions
	# pinned by the 'release' channel or imported from a .ttis file: capture
	# them before the import and re-apply them afterwards.
	declare -A user_versions=()
	for _ver_var in _arg_kmd_version _arg_fw_version _arg_systools_version \
			_arg_smi_version _arg_flash_version _arg_topology_version _arg_sfpi_version; do
		if [[ -n "${!_ver_var}" ]]; then
			user_versions["${_ver_var}"]="${!_ver_var}"
		fi
	done

	# Select the version channel. The default ('release') is applied silently;
	# explicit non-default selections are logged.
	case "${_arg_versions}" in
		rolling)
			log "Version channel: rolling — installing the latest available version of each component"
			;;
		release)
			if fetch_golden_schema; then
				ttis_import_versions "${GOLDEN_SCHEMA_FILE}"
			else
				warn "Falling back to rolling versions (latest of everything)"
			fi
			;;
		*)
			# A path to a .ttis file: full non-interactive import (used by CI/automation).
			log "Version channel: importing state from ${_arg_versions}"
			# shellcheck disable=SC2034
			TTIS_VERBOSE=1
			ttis_import "${_arg_versions}"
			;;
	esac

	if [[ ${#user_versions[@]} -gt 0 ]]; then
		for _ver_var in "${!user_versions[@]}"; do
			printf -v "${_ver_var}" '%s' "${user_versions[${_ver_var}]}"
		done
		log "Component versions given on the command line take precedence over channel pins"
	fi
	unset _ver_var user_versions

	# Post-import defaults so dry-run and a real install resolve the same plan.
	# A .ttis import can overwrite earlier normalization, and non-interactive
	# mode must map reboot=ask to never before either path continues.
	if [[ "${_arg_dry_run}" = "on" ]]; then
		_arg_mode_non_interactive="on"
	fi
	if [[ "${_arg_mode_non_interactive}" = "on" ]]; then
		set_non_interactive_defaults
	fi
	normalize_options || return 1
	disable_unused_container_runtime

	# Dry-run deliberately stops before prompts, sudo, package managers, Python
	# environment creation, payload downloads, clones, wrapper creation, export,
	# or reboot. Read-only release metadata may be fetched to resolve the plan.
	if [[ "${_arg_dry_run}" = "on" ]]; then
		resolve_container_runtime
		resolve_firmware_action
		if [[ "${RESOLVED_FIRMWARE_ACTION}" != "skip" && -z "${_arg_fw_version:-}" ]]; then
			_arg_fw_version=$(fetch_latest_version "tenstorrent/tt-system-firmware" "v") || return 1
		fi
		build_package_registry
		resolve_package_actions
		render_install_plan
		if [[ "${INSTALLER_SOURCE_ONLY}" != "1" ]]; then
			rm -rf -- "${WORKDIR}"
		fi
		return 0
	fi

	# Remember whether non-interactive mode was requested explicitly, before
	# maybe_enable_default_mode can turn it on as part of the default path.
	user_non_interactive="${_arg_mode_non_interactive}"
	maybe_enable_default_mode
	log "Starting installation"

	# Log special mode settings. Values that merely match the installer's
	# defaults are not announced; explicit user selections are.
	if [[ "${user_non_interactive}" = "on" ]]; then
		warn "Running in non-interactive mode"
	fi
	if [[ "${_arg_mode_container}" = "on" ]]; then
		warn "Running in container mode"
	fi
	if [[ "${_arg_install_kmd}" = "off" ]]; then
		warn "KMD installation will be skipped"
	fi
	if [[ "${_arg_install_hugepages}" = "off" ]]; then
		warn "HugePages setup will be skipped"
	fi
	if [[ "${_arg_install_container_runtime}" = "none" ]]; then
		warn "Container runtime installation will be skipped"
	fi
	if [[ "${_arg_install_metalium_container}" = "off" ]]; then
		warn "Metalium container installation will be skipped"
	fi
	if [[ "${_arg_install_forge_container}" = "off" ]] && arg_was_passed "--no-install-forge-container"; then
		warn "Forge container installation will be skipped"
	fi
	if [[ "${_arg_install_sfpi}" = "off" ]]; then
		warn "SFPI installation will be skipped"
	fi
	if [[ "${_arg_install_inference_server}" = "off" ]]; then
		warn "tt-inference-server installation will be skipped"
	fi
	if [[ "${_arg_install_studio}" = "off" ]]; then
		warn "tt-studio installation will be skipped"
	fi
	if [[ "${_arg_install_tt_cli}" = "off" ]]; then
		warn "tt-cli installation will be skipped"
	fi
	# shellcheck disable=SC2154
	if [[ "${_arg_install_tt_flash}" = "off" ]]; then
		warn "TT-Flash installation will be skipped"
	fi
	if [[ "${_arg_update_firmware}" = "off" ]]; then
		warn "Firmware update will be skipped"
	fi
	if [[ "${_arg_update_firmware}" = "force" ]] && arg_was_passed "--update-firmware"; then
		warn "Firmware will be forcibly updated"
	fi
	if [[ "${_arg_install_metalium_models_container}" = "on" ]]; then
		log "Metalium Models container will be installed"
	fi
	if [[ "${_arg_use_uv}" = "on" ]] && arg_was_passed "--use-uv"; then
		log "uv will be used instead of pip for package installation"
	fi

	# Repairs for QuietBox 2 units installed from a preinstaller ISO <= v1.2.0.
	# The welcome-video one needs neither sudo nor network, so it goes first
	# and lands even if a later step fails.
	if [[ "${_arg_mode_container}" = "off" ]]; then
		apply_qb2_hello_world_fix
	fi

	log "Checking for sudo permissions... (may request password)"
	check_has_sudo_perms

	if [[ "${_arg_mode_container}" = "off" ]]; then
		apply_qb2_upgrade_prompt_fix
	fi

	# Set up the TT package repository before the first package manager run, so a
	# broken ppa.tenstorrent.com source from an older installer cannot stop it.
	install_tt_repos ""

	# Install base packages (distro already detected above)

	log "Installing base packages"
	case "${DISTRO_ID}" in
		ubuntu|debian)
			apt_get update
			apt_get install -y "${BASE_SYSTEM_PACKAGES[@]}"
			;;
		fedora)
			sudo dnf install -y "${BASE_SYSTEM_PACKAGES[@]}"
			;;
		rhel|centos)
			sudo dnf install -y "${BASE_BOOTSTRAP_PACKAGES[@]}"
			sudo dnf install -y "${BASE_SYSTEM_PACKAGES[@]}"
			;;
		*) error "Unsupported distribution: ${DISTRO_ID}"; return 1 ;;
	esac

	if [[ "${DISTRO_ID}" = "debian" ]] && ! version_at_least "${VERSION_ID:-0}" 13; then
		warn "rustc and cargo cannot be automatically installed on Debian. Ensure the latest versions are installed before continuing."
		warn "If you are unsure how to do this, use rustup: https://rustup.rs/"
	fi

	# Get Metalium container installation choice
	get_metalium_container_choice

	# Get Forge container installation choice
	get_forge_container_choice

	disable_unused_container_runtime

	# Get tt-inference-server installation choice
	get_inference_server_choice
	get_studio_choice

	# Python package installation preference
	get_python_choice

	# Install container runtime if requested.
	# CONTAINER_PULL_PREFIX prefixes image pulls done during this run. Docker is
	# rootful and, when freshly installed, the user's new "docker" group membership
	# is not active in the current session, so same-session pulls must use sudo.
	# Podman is rootless, so sudo would push images into root's storage where the
	# user's wrapper scripts could not see them; leave the prefix empty there.
	requested_container_runtime="${_arg_install_container_runtime}"
	resolve_container_runtime
	_arg_install_container_runtime="${RESOLVED_CONTAINER_RUNTIME}"
	if [[ "${requested_container_runtime}" = "auto" && "${CONTAINER_RUNTIME_PRESENT}" = "1" ]]; then
		warn "A container runtime is already installed; skipping container runtime installation to avoid reinstalling it or creating package conflicts."
	else
		case "${RESOLVED_CONTAINER_RUNTIME}" in
			podman) install_podman; setup_rootless_podman ;;
			docker) log "No container runtime found, installing Docker"; install_docker; CONTAINER_PULL_PREFIX="sudo" ;;
			none) log "Skipping container runtime installation" ;;
		esac
	fi

	# 1. Build package_registry from TTIS_PACKAGE_MAP (defined in ttis.sh).
	# Format: "package_name|install_flag|version|type"
	# To add a package, edit TTIS_PACKAGE_MAP in ttis.sh — no changes needed here.
	# Build package_registry from TTIS_PACKAGE_MAP + current _arg_* variables.
	# Any extra packages imported from a .ttis file are appended from TTIS_IMPORTED_PACKAGES.
	build_package_registry
	resolve_package_actions
	local -a system_packages=("${SYSTEM_PACKAGES[@]+${SYSTEM_PACKAGES[@]}}")
	local -a system_downgrade_packages=()
	local -a python_packages=("${PYTHON_PACKAGES[@]+${PYTHON_PACKAGES[@]}}")

	# dnf cannot downgrade through install. Keep this environment-dependent
	# check outside resolve_package_actions so that the planner remains pure.
	if [[ "${PKG_MANAGER}" = "dnf" ]]; then
		for key in "${!package_registry[@]}"; do
			IFS='|' read -r pkg_name install_flag version pkg_type <<< "${package_registry[${key}]}"
			[[ "${install_flag}" = "on" && "${pkg_type}" = "system" && -n "${version}" ]] || continue
			installed_version=""
			if rpm -q "${pkg_name}" &>/dev/null; then
				installed_version="$(rpm -q --qf '%{VERSION}-%{RELEASE}' "${pkg_name}")"
			fi
			if [[ -n "${installed_version}" && "${version}" != "${installed_version}" && "$(printf '%s\n%s\n' "${version}" "${installed_version}" | sort -V | head -n 1)" = "${version}" ]]; then
				for i in "${!system_packages[@]}"; do
					[[ "${system_packages[${i}]}" = "${pkg_name}-${version}" ]] && unset 'system_packages[i]'
				 done
				system_downgrade_packages+=("${pkg_name}-${version}")
			fi
		done
		system_packages=("${system_packages[@]}")
	fi

	# 3. Act on the lists
	# Install system packages
	if [[ ${#system_packages[@]} -gt 0 ]]; then
		echo "Installing system packages: ${system_packages[*]}"
		if [[ "${PKG_MANAGER}" = "apt-get" ]]; then
			apt_get install -y "${system_packages[@]}"
		elif [[ "${PKG_MANAGER}" = "dnf" ]]; then
			sudo dnf install -y "${system_packages[@]}"
		fi
	fi

	# Downgrade system packages pinned below the installed version. Only used
	# with dnf; apt handles downgrades in the install above via --allow-downgrades.
	if [[ ${#system_downgrade_packages[@]} -gt 0 ]]; then
		echo "Downgrading system packages: ${system_downgrade_packages[*]}"
		sudo dnf downgrade -y "${system_downgrade_packages[@]}"
	fi

	# Install Python packages
	if [[ ${#python_packages[@]} -gt 0 ]]; then
		echo "Installing Python packages: ${python_packages[*]}"
		if [[ -z "${PYTHON_INSTALL_CMD:-}" ]]; then
			error_exit "PYTHON_INSTALL_CMD is not set. Python package installation cannot proceed."
		fi
		${PYTHON_INSTALL_CMD} "${python_packages[@]}"
	fi

	# Install tt-cli as an isolated uv tool (pinned to TT_CLI_VERSION)
	if [[ "${_arg_install_tt_cli}" = "on" ]]; then
		install_tt_cli
	fi

	# Update firmware using tt-flash
	if [[ "${_arg_update_firmware}" = "off" ]]; then
		log "Skipping firmware update"
	else
		log "Updating firmware"

		# Check if tt-flash is installed and available
		if ! command -v tt-flash &> /dev/null; then
			error_exit "tt-flash is not installed or not in PATH. Please install tt-flash before attempting firmware update."
		fi

		FW_REPO="tenstorrent/tt-system-firmware"
		BACKUP_FW_REPO="tenstorrent/tt-firmware"
		FW_RELEASE_URL="https://github.com/${FW_REPO}/releases/download"
		BACKUP_FW_RELEASE_URL="https://github.com/${BACKUP_FW_REPO}/releases/download"

		if [[ -n "${_arg_fw_version:-}" ]]; then
			FW_VERSION=${_arg_fw_version}
		else
			FW_VERSION=$(fetch_latest_version "${FW_REPO}" "v");
		fi

		cd "${WORKDIR}"

		# Create FW_FILE based on FW_VERSION
		FW_FILE="fw_pack-${FW_VERSION}.fwbundle"

		# Download from GitHub releases
		if ! curl -fsSLO "${FW_RELEASE_URL}/v${FW_VERSION}/${FW_FILE}"; then
			warn "Tried URL ${FW_RELEASE_URL}/v${FW_VERSION}/${FW_FILE}"
			warn "Could not find firmware bundle at main URL- trying backup URL"
			if ! curl -fsSLO "${BACKUP_FW_RELEASE_URL}/v${FW_VERSION}/${FW_FILE}"; then
				error_exit "Could not download firmware bundle. Ensure firmware version is valid."
			fi
		fi

		verify_download "${FW_FILE}"

		if [[ "${_arg_update_firmware}" = "force" ]]; then
			tt-flash flash "${FW_FILE}" --force
		else
			tt-flash flash "${FW_FILE}"
		fi
	fi

	if [[ "${_arg_install_inference_server}" = "on" ]]; then
		install_inference_server
	fi

	if [[ "${_arg_install_studio}" = "on" ]]; then
		install_studio
	fi

	# Install Metalium container if requested
	if [[ "${_arg_install_metalium_container}" = "off" ]]; then
		warn "Skipping Metalium container installation"
	else
		if [[ "${_arg_install_container_runtime}" = "none" ]] && ! check_container_runtime_installed; then
			warn "No container runtime is installed. Cannot install Metalium container."
		else
			install_metalium_container
		fi
	fi

	# Install Metalium Models container if requested
	if [[ "${_arg_install_metalium_models_container}" = "on" ]]; then
		if [[ "${_arg_install_container_runtime}" = "none" ]] && ! check_container_runtime_installed; then
			warn "No container runtime is installed. Cannot install Metalium Models."
		else
			install_metalium_models_container
		fi
	fi

	if [[ "${INSTALLED_IN_VENV}" = "0" ]]; then
		warn "You'll need to run \"source ${VIRTUAL_ENV}/bin/activate\" to use tenstorrent's Python tools."
	fi

	# Install Forge container if requested
	if [[ "${_arg_install_forge_container}" = "off" ]]; then
		warn "Skipping Forge container installation"
	else
		if [[ "${_arg_install_container_runtime}" = "none" ]] && ! check_container_runtime_installed; then
			warn "No container runtime is installed. Cannot install Forge container."
		else
			install_forge_container
		fi
	fi

	log "Please reboot your system to complete the setup."
	log "After rebooting, try running 'tt-smi' to see the status of your hardware."
	if [[ "${_arg_install_metalium_container}" = "on" ]]; then
		log "Use 'tt-metalium' to access the Metalium programming environment"
		log "Usage examples:"
		log "  tt-metalium                   # Start an interactive shell"
		log "  tt-metalium [command]         # Run a specific command"
		log "  tt-metalium python script.py  # Run a Python script"
	fi
	if [[ "${_arg_install_forge_container}" = "on" ]]; then
		log "Use 'tt-forge' to access the Forge programming environment"
		log "Usage examples:"
		log "  tt-forge                   # Start an interactive shell"
		log "  tt-forge [command]         # Run a specific command"
		log "  tt-forge python script.py  # Run a Python script"
	fi
	if [[ "${_arg_install_inference_server}" = "on" ]]; then
		log "Use 'tt-inference-server' to run the inference server"
		log "The inference server has been installed to ~/.local/lib/tt-inference-server"
		log "Usage: tt-inference-server [arguments]"
	fi
	if [[ "${_arg_install_studio}" = "on" ]]; then
		log "Use 'tt-studio' to launch tt-studio"
		log "tt-studio has been installed to ~/.local/lib/tt-studio"
		log "Usage: tt-studio [arguments]"
	fi
	if [[ "${_arg_install_tt_cli}" = "on" ]]; then
		log "Use 'tt' for everything Tenstorrent (tt-cli ${TT_CLI_VERSION}, installed as a uv tool)"
		log "Usage: tt --help"
	fi

	# Export state file if requested (an explicit selection, so ttis output is shown)
	if [[ -n "${_arg_export_schema:-}" ]]; then
		# shellcheck disable=SC2034
		TTIS_VERBOSE=1
		ttis_resolve_versions
		ttis_export "${_arg_export_schema}"
	fi

	# Log successful completion message
	log "✅ Installation completed successfully."
	log "Installation log saved to: ${LOG_FILE}"

	# Auto-reboot if specified
	if [[ "${_arg_reboot_option}" = "always" ]]; then
		log "Auto-reboot enabled. Rebooting now..."
		sudo reboot
	# Otherwise, ask if specified
	elif [[ "${_arg_reboot_option}" = "ask" ]]; then
		if confirm "Would you like to reboot now?"; then
			log "Rebooting..."
			sudo reboot
		fi
	fi
}

# Export only deterministic planning functions for source-based unit tests.
if [[ "${INSTALLER_SOURCE_ONLY}" = "1" ]]; then
	export -f normalize_options resolve_base_packages build_package_registry \
		resolve_package_actions disable_unused_container_runtime \
		resolve_container_runtime resolve_firmware_action \
		render_install_plan render_qb2_fix_plan qb2_legacy_iso_install \
		qb2_hello_world_fix_needed qb2_upgrade_prompt_fix_needed \
		tt_apt_suite tt_pkg_source tt_key_file_ok tt_active_apt_sources \
		tt_check_pkg_source tt_repo_file_state migrate_legacy_tt_repos \
		tt_url_problem tt_comment_legacy_lines tt_backup_name install_tt_repos \
		tt_unreadable_files tt_warn_unreadable
fi

# Start installation unless the generated script is being sourced by a test.
ORIGINAL_ARGS=("$@")
if [[ "${INSTALLER_SOURCE_ONLY}" != "1" ]]; then
	main "$@"
fi

# ] <-- needed because of Argbash

# vim: noai:ts=4:sw=4:ft=bash
