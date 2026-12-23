# tt-installer
Install the tenstorrent software stack with one command.

## Quickstart
```bash
/bin/bash -c "$(curl -fsSL https://github.com/tenstorrent/tt-installer/releases/latest/download/install.sh)"
```
**WARNING:** Take care with this command! Always be careful running unknown code.

## Using tt-metalium
In addition to our system-level tools, this script installs tt-metalium, Tenstorrent's framework for building and running AI models. Metalium is installed as a container using Docker (default) or Podman. You have two container options, both of which can be installed:
- tt-metalium container: 1GB, appropriate for using TT-NN
- tt-metalium Model Demos Container: 10GB, includes a full build of tt-metalium

Using the containers is easy- just run `tt-metalium` or `tt-metalium-models`. By default, this will launch the container with your home directory mounted so you can access your files. You can also run `tt-metalium <command>` to run commands inside the container, such as `tt-metalium "python3"`.

For more about Metalium and TTNN, check out the [examples page](https://docs.tenstorrent.com/tt-metal/latest/ttnn/ttnn/usage.html#basic-examples). For more information about the container, see [this page](https://github.com/tenstorrent/tt-installer/wiki/Using-the-tt%E2%80%90metalium-container) on the wiki.

## Using Python Tools
tt-installer installs two Python tools on your system:
1. tt-smi: Tenstorrent's System Management Interface
2. tt-flash: Utility to update your firmware

Running `tt-smi` launches the interface where you can see your hardware status and confirm the install worked properly.

## Full List of Functions
tt-installer performs the following actions on your system:
1. Installs base packages the software stack depends on
2. Adds the Tenstorrent package repository (Cloudsmith, `https://dl.cloudsmith.io/public/tenstorrent/main/`) to your package manager. It replaces the `ppa.tenstorrent.com` source that older versions of the installer added. See [Package repositories](#package-repositories).
3. Installs Tenstorrent software from the package repository, including:
   - Kernel-Mode Driver (KMD)
   - System tools and HugePages configuration
   - Python packages (tt-flash, tt-smi, etc.)
   - tt-cli (the `tt` command), as an isolated [uv](https://github.com/astral-sh/uv) tool
4. Updates your card's firmware using tt-flash
5. Installs a container runtime if one is not already present (Docker by default, Podman optional)
6. Installs tt-metalium as a container and configures the wrapper script for convenient access
7. Installs tt-studio and tt-inference-server, our user-friendly model runtime systems

The installer will ask the user to make choices about Python environments and tt-metalium. If you wish to configure the installation more granularly, see [Advanced Usage](#advanced-usage).

## Advanced Usage
The installer supports command-line arguments for customization. For a full list of available arguments and their environment variable equivalents, please see [this page](https://github.com/tenstorrent/tt-installer/wiki/Customizing-your-installation) on the wiki.

To install from a local file, download the latest install.sh:
```bash
curl -fsSL https://github.com/tenstorrent/tt-installer/releases/latest/download/install.sh -O
chmod +x install.sh
./install.sh
```

To see all available options:
```bash
./install.sh --help
```

To install without prompting the user:
```bash
./install.sh --mode-non-interactive
```

To preview the resolved installation plan without changing the host:
```bash
./install.sh --dry-run --mode-non-interactive
```
Dry-run suppresses package-manager operations, privileged commands, Python
environment creation, installation payload downloads, repository clones,
wrapper creation, firmware flashing, state export, and reboot. Read-only
detection, release metadata lookup, and validation still run so the preview
reflects the selected distribution, channel, packages, runtime, and firmware
policy.

Dry-run uses the installer's existing channel tools. `jq` is required for
the `release` channel and imported `.ttis` files; `curl` is required for
release and rolling metadata lookups. The preview is not a full simulation:
package availability, network results, and runtime behavior can still change
after the plan is shown.

For a local multi-distro smoke test in Docker, run `make test-docker`.
It rebuilds `install.sh` with the same `make` target used for a local build,
then runs the dry-run harnesses in Ubuntu, Debian, and Fedora containers.

To skip certain components:
```bash
./install.sh --no-install-kmd --no-install-hugepages
```

### Container runtime selection

By default (`--install-container-runtime=auto`) the installer checks whether
Docker or Podman is already installed. If one is found, it is left untouched (a
warning is printed and installation is skipped, avoiding a pointless reinstall
and possible package conflicts). If neither is found, Docker is installed.

To force a specific runtime regardless of what is installed:
```bash
./install.sh --install-container-runtime=docker   # or podman
```

To skip container runtime installation entirely:
```bash
./install.sh --install-container-runtime=none
```
(`no` is still accepted as a deprecated alias for `none`.)

To specify versions:
```bash
./install.sh --kmd-version=1.34 --fw-version=18.3.0
```
Version arguments given on the command line always take precedence over versions
pinned by a [version channel](#version-channels); components without an explicit
argument keep the channel's behavior.

### Python versioning

By default, we install your distro's python3. If you want to specify a different Python version (e.g. 3.10 on Fedora 43), you can use [uv](https://github.com/astral-sh/uv) and specify a version like so:
```bash
./install.sh --use-uv --python-version 3.10
```

### tt-cli

The installer installs [tt-cli](https://github.com/tenstorrent/tt-cli) (the
`tt` command, PyPI package `tenstorrent`) as an isolated
[uv tool](https://docs.astral.sh/uv/guides/tools/), not into the Tenstorrent
venv. It gets its own virtual environment under uv's tool directory and the
`tt` executable is linked into `~/.local/bin`, so it is available globally
whichever `--python-choice` you pick and can manage its own environment
(`tt self update`). uv is installed for this if it is not already present,
even with `--no-use-uv`.

tt-cli is pinned per installer release (like uv): each release installs the
exact version recorded in `install.m4`, bumped with `make bump-tt-cli`. To
skip it:
```bash
./install.sh --no-install-tt-cli
```

### Version channels

By default the installer pins component versions to a tested **golden baseline**
that ships with each release. Control this with `--versions`:

```bash
# Default: install the golden baseline pinned to this release
./install.sh --versions=release

# Install the latest available version of every component
./install.sh --versions=rolling

# Reproduce an exact configuration from an exported state file
# (this is a full, non-interactive import — used for CI/automation)
./install.sh --versions=/path/to/state.ttis
```

Whichever channel is selected, explicit version arguments (e.g.
`--fw-version=18.3.0`) override the pinned version of that component.

`--export-schema /path/to/state.ttis` writes the resolved state of an install to
a `.ttis` file. It is a developer/CI feature for capturing a configuration to
replay later and is not needed for a normal install.

Pinned channels can move you *backwards*: if you previously installed with
`--versions=rolling` (or manually installed newer packages) and later re-run
with `--versions=release` or a `.ttis` file, the pinned versions may be older
than what is on your system. The installer handles this by passing
`--allow-downgrades` to apt, and on dnf-based distros by routing packages whose
pinned version is below the installed one through `dnf downgrade` (dnf's
`install` command cannot downgrade a package).

Note that the installer requires superuser (sudo) permisssions to install packages, add DKMS modules, and configure hugepages.

### Package repositories
Tenstorrent system packages (tenstorrent-dkms, tenstorrent-tools, sfpi) come
from the Cloudsmith repository `https://dl.cloudsmith.io/public/tenstorrent/main`,
which replaces the older `ppa.tenstorrent.com`. The installer sets the repository
up before it installs any package:

- Ubuntu/Debian: `/etc/apt/sources.list.d/tenstorrent.list` with
  `deb [signed-by=/etc/apt/keyrings/tenstorrent-main.asc] <base URL>/deb/<ubuntu|debian> <suite> main`.
  If another apt file already has an active entry for the repository (for example
  the one Cloudsmith's setup script writes), the installer uses that entry and
  does not download the key or write its own file.
- Fedora: `/etc/yum.repos.d/tenstorrent.repo` with
  `<base URL>/rpm/fedora/<VERSION_ID>/$basearch` and `.../noarch`.
  RHEL and CentOS use `<base URL>/rpm/el/<major version>/...`. dnf imports the
  signing key from the URL in the file.

Before it changes any file, the installer downloads the signing key and checks
that it is an OpenPGP public key. If the download fails or is not a key, the
installer stops, and no package source or key file is changed.

Re-running the installer moves a system from `ppa.tenstorrent.com` to the new
repository. It overwrites its own two files, and removes
`/etc/apt/keyrings/tt-pkg-key.asc` when only its old entry used that key.
Other package sources that still use `ppa.tenstorrent.com` are turned off so they
cannot break `apt-get update` or shadow the new repository:

- In apt one-line files (`sources.list`, `*.list`), each active `deb` or
  `deb-src` line for the old site is commented out. Other lines stay as they are.
- A deb822 `.sources` file or a dnf `.repo` file whose active entries all use only
  the old site is moved aside.
- Each changed file keeps a backup next to it: `<file>.bak`, or `<file>.1.bak`,
  `<file>.2.bak`, ... when that name exists. An existing backup is never
  overwritten. apt and dnf ignore these names.
- Only addresses count: a URI whose host is `ppa.tenstorrent.com`, also with a
  port (`ppa.tenstorrent.com:443`) or user info (`user:pass@ppa.tenstorrent.com`).
  The name in a comment line, in a trailing comment of an apt one-line entry, in
  the path of another host, or as part of another host name does not count.
- Entries that are commented out or turned off (apt `Enabled:` no, false, off, 0,
  disable, without; dnf `enabled=` 0, no, false, off; any case) are not touched,
  so a second run changes nothing.
- Not changed, only reported with a warning: a `.sources` or `.repo` file that has
  the old site and other addresses (also in one entry), a `.list` file that is
  a symbolic link (the installer does not edit link targets), and a source file
  that the user who runs the installer cannot read (the installer does not read
  it with sudo, and keeps `tt-pkg-key.asc` because such a file might use it).
  Until you turn off the old-site entry in such a file, `apt-get update` or dnf
  can fail.

To install from another repository with the same layout (for example a staging
repository), set these environment variables:

- `TT_INSTALLER_REPO_BASE_URL` replaces `https://dl.cloudsmith.io/public/tenstorrent/main`
  in the paths above. A trailing `/` is removed.
- `TT_INSTALLER_REPO_KEY_URL` replaces the signing key URL,
  `https://dl.cloudsmith.io/public/tenstorrent/main/gpg.A10C91B6048E337B.key`.
  It is required when `TT_INSTALLER_REPO_BASE_URL` is set to any other address,
  because a Cloudsmith key file name holds the key ID and cannot be derived from
  the base URL.

Both values must start with `https://` or `http://` and must not contain blanks,
control characters or `#` (apt and dnf read `#` as the start of a comment).
Otherwise the installer stops before it changes anything.
With `http://` the installer prints a warning: the key or the packages are then
not protected in transit. Use `http://` only for a trusted local mirror.

### Verifying release assets

Every release asset (`install.sh`, `ttis.sh`, `SHA256SUMS`) is published with a
signed [build provenance attestation](https://docs.github.com/en/actions/security-for-github-actions/using-artifact-attestations)
that cryptographically binds the asset to this repository, its release
workflow, and the tagged commit it was built from. To verify a download before
running it:

```bash
curl -fsSLO https://github.com/tenstorrent/tt-installer/releases/latest/download/install.sh
gh attestation verify install.sh --repo tenstorrent/tt-installer
```

Verification fails if the asset was modified after the release workflow built
it, or was built anywhere other than this repository's release pipeline.

The build is also reproducible: the release pipeline compiles `install.m4`
with a digest-pinned argbash image via `scripts/build-install-sh.sh`, so the
assets can be rebuilt byte-for-byte from the tagged source and compared
against the published release — no trust in GitHub's release storage or
attestation infrastructure required:

```bash
scripts/reproduce-release.sh v<version>
```

## Using in CI

tt-installer ships a composite GitHub Action that installs the stack at a
verified-working version set in one step. Pin the `release` channel to get a
known-good baseline, then run your own steps against it. This is handy for two
things:

- **Release gating** — install the verified baseline and run smoke tests to
  confirm a single-package bump didn't break the customer experience.
- **Dev bisection** — install the verified baseline, upgrade *one* package, run
  your tests. If they break, the upgrade is the cause.

Pin the action to a released installer version (the action runs the `install.sh`
from that same release, so the action and installer stay in lockstep). Pick a
version from the [releases page](https://github.com/tenstorrent/tt-installer/releases)
or the Marketplace listing — the examples below use `v3.2.0`.

```yaml
# Dev bisection: known-good baseline, then test your change
- uses: tenstorrent/tt-installer@v3.2.0
  with:
    channel: release          # verified-working version set
- run: pip install --upgrade my-tt-package==1.2.3   # the change under test
- run: pytest tests/          # if this breaks, it's your package
```

The action works on a runner with a Tenstorrent card (full install, the default)
or on a hardware-less runner via `mode: container`, which skips the parts that
need a device (KMD, HugePages, SFPI, container runtime):

```yaml
- uses: tenstorrent/tt-installer@v3.2.0
  with:
    channel: release
    mode: container           # runs on a plain ubuntu runner, no TT card
```

The runner must allow passwordless `sudo` (the installer adds DKMS modules and
configures HugePages). Firmware updates are **off by default** so CI never
flashes a device.

### Action inputs

| Input | Default | Description |
| ----- | ------- | ----------- |
| `channel` | `release` | `--versions`: `release` (golden baseline), `rolling` (latest of everything), or a path to a `.ttis` file. |
| `mode` | `hardware` | `hardware` (full install) or `container` (adds `--mode-container`). |
| `update-firmware` | `off` | `--update-firmware`: `on`, `off`, or `force`. |
| `container-runtime` | `auto` | `--install-container-runtime`: `auto` (install Docker unless a runtime is already present), `docker`, `podman`, or `none`. Ignored when `mode: container`. |
| `installer-version` | _(auto)_ | tt-installer release to fetch `install.sh` from. Defaults to the ref the action was called at (e.g. a `vX` tag), falling back to `latest`. |
| `export-schema-path` | `${{ runner.temp }}/tt-installer-state.ttis` | Where the resulting `.ttis` state file is written. |
| `extra-args` | _(empty)_ | Extra arguments appended verbatim, e.g. `--no-install-tt-topology`. |
| `github-token` | `${{ github.token }}` | Passed to `--github-token` to avoid API rate limits. |
| `upload-artifact` | `true` | Upload the exported `.ttis` as a workflow artifact. |

### Action outputs

| Output | Description |
| ------ | ----------- |
| `schema-path` | Absolute path to the exported `.ttis` state file. |
| `installer-version` | The tt-installer release `install.sh` was sourced from. |
| `channel` | The version channel that was used. |

## Distro Compatibility
Our preferred OS is Ubuntu 22.04.5 LTS (Jammy Jellyfish). Other operating systems will not be prioritized for support or features.
For more information, please see this compatibility matrix:
| OS     | Version     | Working? | Notes                                     |
| ------ | ----------- | -------- | ----------------------------------------- |
| Ubuntu | 24.04.2 LTS | Yes      | None                                      |
| Ubuntu | 22.04.5 LTS | Yes      | None                                      |
| Ubuntu | 20.04.6 LTS | No       | Deprecated                                |
| Debian | 13.3        | Yes      | Curl is not installed by default          |
| Fedora | 43          | Yes      | May require restart after base package install |
| Fedora | 42          | Yes      | May require restart after base package install |
| Other DEB-based distros  | N/A          | N/A     | Unsupported but may work |
| Other RPM-based distros  | N/A          | N/A     | Unsupported but may work |
| Arch Linux | N/A     | No       | Unsupported  |
| NixOS      | N/A     | No       | Unsupported, but some TT software is in nixpkgs (unofficial, use at own risk) |
