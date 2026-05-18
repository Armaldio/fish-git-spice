function git_spice_status -d "Show git-spice stack status in prompt"
    # Resolve the status binary path
    set -l bin ""

    if type -q git-spice-status
        set bin "git-spice-status"
    else if test -f "$_fish_git_spice_plugin_dir/bin/git-spice-status"
        set bin "$_fish_git_spice_plugin_dir/bin/git-spice-status"
    else
        return
    end

    # Build the execution arguments
    set -l args --format "$fish_git_spice_status_format" --timeout "$fish_git_spice_status_timeout"

    if test "$fish_git_spice_status_cr_status" = "true"
        set -a args --cr-status
    end

    if test "$fish_git_spice_status_cr_comments" = "true"
        set -a args --cr-comments
    end

    # Execute the binary safely, silencing error messages
    $bin $args 2>/dev/null
end
