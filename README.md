# 🌶️ fish-git-spice

[![CI](https://github.com/armaldio/fish-git-spice/actions/workflows/ci.yml/badge.svg)](https://github.com/armaldio/fish-git-spice/actions/workflows/ci.yml)

A premium, high-performance (<2ms), zero-config cross-shell status plugin for [git-spice](https://abhinav.github.io/git-spice/) (stacked pull requests for GitHub/GitLab). Supports **Fish**, **Zsh**, and **Bash** out of the box with automatic in-place compilation.

---

## 🚀 Quick Installation

Thanks to the built-in **zero-config auto-compilation**, installing using any shell package manager will automatically download and build the optimized Go utility locally on its first run!

### 1. Load the Plugin

| Shell / Manager | Command / Setup |
|---|---|
| **Fish** (Fisher) | `fisher install armaldio/fish-git-spice` |
| **Fish** (OMF) | `omf install https://github.com/armaldio/fish-git-spice` |
| **Zsh** (Oh My Zsh) | Clone to `$ZSH_CUSTOM/plugins/git-spice-status` & add `git-spice-status` to `plugins` |
| **Zsh** (Zplug) | `zplug "armaldio/fish-git-spice", use:"git-spice-status.plugin.zsh"` |
| **Zsh** (Antigen) | `antigen bundle armaldio/fish-git-spice` |
| **Zsh** (Zinit) | `zinit load armaldio/fish-git-spice` |
| **Bash** (Basher) | `basher install armaldio/fish-git-spice` |

*For manual setups (or if you already have the Go compiler and want a global install), run `make install` to compile globally and copy the binary to `$HOME/go/bin`.*

### 📦 Installing Pre-compiled Binaries (No Go Compiler Required)

If you do not have a Go compiler installed, you can install the pre-compiled binary instantly for your OS and architecture using a single `curl` command:

```bash
curl -fsSL https://raw.githubusercontent.com/armaldio/fish-git-spice/main/install.sh | bash
```

The script will automatically detect your OS/architecture, download the latest matching binary from GitHub Releases, make it executable, and move it to your `$PATH` (installing to `/usr/local/bin` or `~/.local/bin` depending on permissions).

Once installed, simply load the shell plugin using any of the package managers below. The scripts will automatically detect your pre-compiled binary in the `$PATH` and work instantly!

### 2. Configure Your Prompt

Add the status hook to your active shell prompt:

* **Fish**: Append `(git_spice_status)` inside your existing `fish_prompt` function. For example, a standard prompt integrating stack status alongside your working directory looks like:
  ```fish
  # ~/.config/fish/functions/fish_prompt.fish
  function fish_prompt
      set_color cyan
      echo -n (prompt_pwd)       # Show current working directory
      set_color normal
      echo -n (git_spice_status) # Show git-spice status (silently skipped if untracked)
      echo -n " > "              # Prompt indicator
  end
  ```
* **Zsh**: Enable prompt expansion and place `$GIT_SPICE_STATUS` in `PROMPT`/`PS1`:
  ```zsh
  setopt PROMPT_SUBST
  PROMPT='%F{cyan}%~%f$GIT_SPICE_STATUS %# '
  ```
* **Bash**: Escape the status variable inside your `PS1` declaration:
  ```bash
  PS1='[\u@\h \W]\$GIT_SPICE_STATUS\$ '
  ```

---

## 🎨 Configuration & Customization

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

*Example Minimalist Format*: `%l/%t%r%P` $\to$ `2/4 🔄 ⬆️`

---

## 🧪 Development & Local Testing

If you are modifying this plugin or testing it locally, use the following tools:

### Run Automated Tests
* **Unit Tests**: `make test` or `go test -v ./...`
* **E2E Integration Test**: `./test-integration.sh` *(automatically sets up a mock Git stack and verifies prompt outputs)*

### Test Local Modifications in Shell Managers
* **Fish**: Run `fisher install .` from your local workspace.
* **Zsh (Zplug)**: Load using `zplug "/path/to/fish-git-spice", from:local, use:"git-spice-status.plugin.zsh"`
* **Zsh (Oh My Zsh)**: Symlink into custom plugins: `ln -s /path/to/fish-git-spice $ZSH_CUSTOM/plugins/git-spice-status`
* **Bash (Basher)**: Link locally: `basher link /path/to/fish-git-spice armaldio/fish-git-spice`

---

## 🚀 Starship Prompt Integration

If you use [Starship](https://starship.rs/), you can integrate the stack status directly into your prompt as a custom module!

### 1. Define the Custom Command
Add the custom module definition to the bottom of your `~/.config/starship.toml`:
```toml
[custom.git_spice]
command = "git-spice-status"
when = "true" # The binary is extremely fast (<2ms) and handles its own checks natively
format = "[$output]($style) "
style = "bold red"
```

### 2. Include in your Prompt Format
Ensure you insert `${custom.git_spice}` directly after `$git_branch` in your global `format` list at the top of your `starship.toml`:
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

## 🛠️ Advanced: Raw JSON API

For custom prompts or scripting languages, you can query the raw computed metrics directly in JSON format:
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

## 📄 License

Distributed under the MIT License. See [LICENSE](LICENSE) for details.
