# 🌶️ git-spice-status

[![CI](https://github.com/armaldio/fish-git-spice/actions/workflows/ci.yml/badge.svg)](https://github.com/armaldio/fish-git-spice/actions/workflows/ci.yml)

A premium, high-performance (<2ms), zero-config stack status module designed **exclusively for the [Starship](https://starship.rs/) prompt** (working with Zsh, Fish, Bash, etc.) to integrate stacked branch data from [git-spice](https://abhinav.github.io/git-spice/).

---

## 🚀 Quick Installation

To install the latest pre-compiled binary instantly for your OS and architecture, run:

```bash
curl -fsSL https://raw.githubusercontent.com/armaldio/fish-git-spice/main/install.sh | bash
```

The script will:
1. Detect your platform (Linux/macOS) and CPU architecture (AMD64/ARM64).
2. Download the optimized binary from the latest GitHub Release.
3. Place it in your `$PATH` (e.g., `/usr/local/bin` or `~/.local/bin`).

*If you prefer compiling locally, clone the repo and run `make install`.*

---

## ⚡ Starship Integration (Zero Config, Zero Hooks)

Because our Go binary **natively and intelligently handles its own caching** (by monitoring `.git` folder modification times), it takes **less than 0.5ms** on 99% of prompt render cycles. 

It automatically detects any branch checkout, commit, staging, or `git-spice` stack changes to synchronously update your prompt—giving you **100% fresh, lag-free stack status with absolutely zero shell hooks**!

### 1. Configure Starship
Add the custom module definition to the bottom of your `~/.config/starship.toml`:
```toml
[custom.git_spice]
command = "git-spice-status"
when = "true" # Binary is optimized to execute in <0.5ms when idle or outside Git repos
format = "[$output]($style) "
style = "bold red"
```

And ensure you place `${custom.git_spice}` directly after `$git_branch` in your global `format` list at the top of your `starship.toml`:
```toml
format = """
$directory\
$git_branch\
${custom.git_spice}\
$git_status\
$character
"""
```

---

## 🎨 Customization

Customize the format, timeouts, or PR sync behaviors via environment variables in your shell config:

### Configuration Options
* **Format Variable**: `fish_git_spice_status_format` / `ZSH_GIT_SPICE_STATUS_FORMAT` / `BASH_GIT_SPICE_STATUS_FORMAT` (Default: `🌶️ [%l/%t]%R%P%C`)
* **Timeout (ms)**: `fish_git_spice_status_timeout` / `ZSH_GIT_SPICE_STATUS_TIMEOUT` / `BASH_GIT_SPICE_STATUS_TIMEOUT` (Default: `200`)
* **Fetch PR/CR Status**: `fish_git_spice_status_cr_status` / `ZSH_GIT_SPICE_STATUS_CR_STATUS` / `BASH_GIT_SPICE_STATUS_CR_STATUS` (Default: `false` to avoid API lags)
* **Fetch PR/CR Comments**: `fish_git_spice_status_cr_comments` / `ZSH_GIT_SPICE_STATUS_CR_COMMENTS` / `BASH_GIT_SPICE_STATUS_CR_COMMENTS` (Default: `false`)

### Format Tokens
- `%l` / `%t`: Current stack level / Total stack height (e.g. `[2/4]`)
- `%b`: Current branch name
- `%R` / `%r`: Out-of-sync restack indicators (` 🔄` stack-wide / branch-specific)
- `%P`: Remote push warning (` ⬆️`)
- `%p` / `%s`: Change Request PR number (`#45`) / status emoji (🟢 open, 🟣 merged, 🔴 closed)
- `%C`: Unresolved comments indicator (` 💬<count>`)

---

## 🛠️ Advanced: Raw JSON API

For custom scripts or integrations, you can query the raw computed metrics directly in JSON format:
```bash
git-spice-status --json
```

**JSON response snippet:**
```json
{
  "in_repository": true,
  "tracked": true,
  "branch_name": "feature-c",
  "level": 2,
  "total": 4,
  "current_needs_restack": false,
  "stack_needs_restack": true,
  "needs_push": true,
  "pr_number": "#45",
  "pr_status": "open",
  "pr_unresolved_comments": 3
}
```

---

## 🧪 Development & Local Testing

### Run Automated Tests
* **Unit Tests**: `make test` or `go test -v ./...`
* **E2E Integration Test**: `./test-integration.sh` *(automatically verifies outputs)*

### Version Bumping & Releases
Use the integrated `svu` task runners to bump and tag new releases locally:
* `make version-patch`: Increment patch release tag (e.g., `v0.1.0` $\to$ `v0.1.1`).
* `make version-minor`: Increment minor release tag (e.g., `v0.1.0` $\to$ `v0.2.0`).
* `make version-major`: Increment major release tag (e.g., `v0.1.0` $\to$ `v1.0.0`).

Pushing the new tag triggers the CI action to cross-compile and publish standard binaries automatically.

---

## 📄 License

Distributed under the MIT License. See [LICENSE](LICENSE) for details.
