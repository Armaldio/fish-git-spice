# git-spice-status Bash Integration
#
# To use this in your Bash shell:
# 1. Source this file in your ~/.bashrc:
#    source /path/to/bash/git-spice-status.bash
# 2. Add \$GIT_SPICE_STATUS to your PS1 prompt (note the escaped dollar sign):
#    PS1='[\u@\h \W]\$GIT_SPICE_STATUS\$ '

# Find the absolute root directory of this script to identify plugin root
BASH_GIT_SPICE_PLUGIN_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
export BASH_GIT_SPICE_PLUGIN_DIR

# Set default configuration variables if not already set
if [ -z "$BASH_GIT_SPICE_STATUS_FORMAT" ]; then
    export BASH_GIT_SPICE_STATUS_FORMAT="🌶️ [%l/%t]%R%P%C"
fi

if [ -z "$BASH_GIT_SPICE_STATUS_TIMEOUT" ]; then
    export BASH_GIT_SPICE_STATUS_TIMEOUT="200"
fi

if [ -z "$BASH_GIT_SPICE_STATUS_CR_STATUS" ]; then
    export BASH_GIT_SPICE_STATUS_CR_STATUS="false"
fi

if [ -z "$BASH_GIT_SPICE_STATUS_CR_COMMENTS" ]; then
    export BASH_GIT_SPICE_STATUS_CR_COMMENTS="false"
fi

# Find binary path helper
_git_spice_status_find_bin() {
    local bin="$BASH_GIT_SPICE_PLUGIN_DIR/bin/git-spice-status"
    if [ -f "$bin" ]; then
        echo "$bin"
        return
    fi

    # Try auto-compiling if Go is installed
    if command -v go >/dev/null 2>&1 && [ -f "$BASH_GIT_SPICE_PLUGIN_DIR/main.go" ]; then
        echo "[git-spice-status] Compiling helper binary..." >&2
        mkdir -p "$BASH_GIT_SPICE_PLUGIN_DIR/bin"
        go build -o "$bin" "$BASH_GIT_SPICE_PLUGIN_DIR/main.go" >&2
        if [ -f "$bin" ]; then
            echo "$bin"
            return
        fi
    fi

    # Fallbacks
    if command -v git-spice-status >/dev/null 2>&1; then
        echo "git-spice-status"
    elif [ -f "$HOME/go/bin/git-spice-status" ]; then
        echo "$HOME/go/bin/git-spice-status"
    fi
}

# Dynamic update function called by PROMPT_COMMAND
git_spice_status_prompt_cmd() {
    local bin
    bin=$(_git_spice_status_find_bin)
    if [ -z "$bin" ]; then
        export GIT_SPICE_STATUS=""
        return
    fi

    local args=()
    args+=(--format "$BASH_GIT_SPICE_STATUS_FORMAT")
    args+=(--timeout "$BASH_GIT_SPICE_STATUS_TIMEOUT")

    if [ "$BASH_GIT_SPICE_STATUS_CR_STATUS" = "true" ]; then
        args+=(--cr-status)
    fi
    if [ "$BASH_GIT_SPICE_STATUS_CR_COMMENTS" = "true" ]; then
        args+=(--cr-comments)
    fi

    # Run the compiled Go executable silently
    export GIT_SPICE_STATUS=$($bin "${args[@]}" 2>/dev/null)
}

# Register the prompt command hook safely in Bash
if [[ "$PROMPT_COMMAND" != *git_spice_status_prompt_cmd* ]]; then
    if [ -z "$PROMPT_COMMAND" ]; then
        PROMPT_COMMAND="git_spice_status_prompt_cmd"
    else
        PROMPT_COMMAND="git_spice_status_prompt_cmd; $PROMPT_COMMAND"
    fi
fi
