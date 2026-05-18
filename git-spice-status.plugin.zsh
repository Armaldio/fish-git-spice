# git-spice-status Zsh Integration / Zsh Plugin
#
# Designed to work out-of-the-box with Zsh plugin managers:
# - Oh My Zsh (as custom plugin)
# - Zplug
# - Antigen
# - Zinit
# - Sheldon
#
# To use:
# 1. Load the plugin via your plugin manager.
# 2. Add $GIT_SPICE_STATUS to your PROMPT or PS1.
# 3. Enable prompt parameter expansion: setopt PROMPT_SUBST

# Set default configuration variables if not already set
if [[ -z "$ZSH_GIT_SPICE_STATUS_FORMAT" ]]; then
    export ZSH_GIT_SPICE_STATUS_FORMAT="🌶️ [%l/%t]%R%P%C"
fi

if [[ -z "$ZSH_GIT_SPICE_STATUS_TIMEOUT" ]]; then
    export ZSH_GIT_SPICE_STATUS_TIMEOUT="200"
fi

if [[ -z "$ZSH_GIT_SPICE_STATUS_CR_STATUS" ]]; then
    export ZSH_GIT_SPICE_STATUS_CR_STATUS="false"
fi

if [[ -z "$ZSH_GIT_SPICE_STATUS_CR_COMMENTS" ]]; then
    export ZSH_GIT_SPICE_STATUS_CR_COMMENTS="false"
fi

# Resolve the plugin root directory containing this sourced script
_zsh_git_spice_plugin_dir="${0:A:h}"
if [[ "$_zsh_git_spice_plugin_dir" == *"git_spice_status_precmd"* ]]; then
    # Fallback to globally exposed variable if sourced inside precmd hook context
    _zsh_git_spice_plugin_dir="${ZSH_GIT_SPICE_PLUGIN_DIR}"
else
    export ZSH_GIT_SPICE_PLUGIN_DIR="$_zsh_git_spice_plugin_dir"
fi

# Find binary path helper
_git_spice_status_find_bin() {
    local bin="$ZSH_GIT_SPICE_PLUGIN_DIR/bin/git-spice-status"
    if [[ -f "$bin" ]]; then
        echo "$bin"
        return
    fi

    # Try auto-compiling if Go is installed
    if command -v go >/dev/null 2>&1 && [[ -f "$ZSH_GIT_SPICE_PLUGIN_DIR/main.go" ]]; then
        echo "[git-spice-status] Compiling helper binary..." >&2
        mkdir -p "$ZSH_GIT_SPICE_PLUGIN_DIR/bin"
        go build -o "$bin" "$ZSH_GIT_SPICE_PLUGIN_DIR/main.go" >&2
        if [[ -f "$bin" ]]; then
            echo "$bin"
            return
        fi
    fi

    # Fallbacks
    if command -v git-spice-status >/dev/null 2>&1; then
        echo "git-spice-status"
    elif [[ -f "$HOME/go/bin/git-spice-status" ]]; then
        echo "$HOME/go/bin/git-spice-status"
    fi
}

# Dynamic update function called by Zsh hook
git_spice_status_precmd() {
    local bin
    bin=$(_git_spice_status_find_bin)
    if [[ -z "$bin" ]]; then
        export GIT_SPICE_STATUS=""
        return
    fi

    local args=()
    args+=(--format "$ZSH_GIT_SPICE_STATUS_FORMAT")
    args+=(--timeout "$ZSH_GIT_SPICE_STATUS_TIMEOUT")

    if [[ "$ZSH_GIT_SPICE_STATUS_CR_STATUS" == "true" ]]; then
        args+=(--cr-status)
    fi
    if [[ "$ZSH_GIT_SPICE_STATUS_CR_COMMENTS" == "true" ]]; then
        args+=(--cr-comments)
    fi

    # Run the compiled Go executable silently
    export GIT_SPICE_STATUS=$($bin "${args[@]}" 2>/dev/null)
}

# Safe hook loading
autoload -Uz add-zsh-hook
add-zsh-hook precmd git_spice_status_precmd
