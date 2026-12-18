# Fish shell configuration.

# ~/.local/bin holds programs installed outside the package manager (waycalc)
fish_add_path "$HOME/.local/bin"

if status is-interactive
    # CachyOS ships a ready-made fish setup (greeting, aliases, plugins): use it when present.
    if test -f /usr/share/cachyos-fish-config/cachyos-config.fish
        source /usr/share/cachyos-fish-config/cachyos-config.fish
    else
        # Other distros: a simple system info greeting
        function fish_greeting
            type -q fastfetch; and fastfetch
        end
    end

    # Starship prompt (config: ~/.config/starship.toml) with a transient prompt:
    # after you press Enter, the old prompt shrinks to the arrow and the time.
    if type -q starship
        function starship_transient_prompt_func
            starship module character
        end
        function starship_transient_rprompt_func
            starship module time
        end
        starship init fish | source
        enable_transience
    end
end
