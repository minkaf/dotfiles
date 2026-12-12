source /usr/share/cachyos-fish-config/cachyos-config.fish

# overwrite greeting
# potentially disabling fastfetch
function fish_greeting
end

function fish_user_key_bindings
    bind ctrl-x,ctrl-f 'tmux-sessionizer'
end


fish_add_path "$HOME/.local/bin"
set -gx EDITOR nvim
