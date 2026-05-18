# git-spice-status Fish Shell configuration initializer

# Resolve plugin absolute root directory
set -l plugin_dir (dirname (dirname (status current-filename)))
set -g _fish_git_spice_plugin_dir $plugin_dir

# Set default prompt format if not already customized by the user
if not set -q fish_git_spice_status_format
    set -g fish_git_spice_status_format "🌶️ [%l/%t]%R%P%C"
end

# Set default execution timeout (in ms) to prevent lag
if not set -q fish_git_spice_status_timeout
    set -g fish_git_spice_status_timeout 200
end

# Define binary name or custom path
if not set -q fish_git_spice_status_bin
    set -g fish_git_spice_status_bin "git-spice-status"
end

# By default, do not trigger slow remote API calls in prompt
if not set -q fish_git_spice_status_cr_status
    set -g fish_git_spice_status_cr_status "false"
end

if not set -q fish_git_spice_status_cr_comments
    set -g fish_git_spice_status_cr_comments "false"
end
