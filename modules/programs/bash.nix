{
  flake.homeModules.bash = {
    config,
    lib,
    pkgs,
    ...
  }: {
    programs.bash = {
      enable = true;

      # Sources bash-completion very early (order 100) inside ~/.bashrc. For
      # completion definitions of *system* packages, NixOS needs
      # `environment.pathsToLink = ["/share/bash-completion"]` (nixosModules.shells).
      enableCompletion = true;

      historySize = 100000;
      historyFileSize = 200000;
      historyControl = [
        "ignoredups"
        "ignorespace"
      ];

      shellOptions = [
        "histappend"
        "checkwinsize"
      ];

      initExtra = lib.mkMerge [
        # Environment from home/shared/nushell.nix (loginFile/configFile).
        # `initExtra` only runs for interactive shells, which is what the old
        # login/config files were for.
        (lib.mkOrder 50
          /*
          bash
          */
          ''
            # Wine prefix
            export WINEPREFIX="$HOME/.wine64"

            # Use the gpg-agent ssh socket unless something already set it.
            [[ -n ''${SSH_AUTH_SOCK:-} ]] || export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/gnupg/S.gpg-agent.ssh"
            [[ -n ''${SSH_ASKPASS:-} ]] || export SSH_ASKPASS="${pkgs.x11_ssh_askpass}/libexec/x11-ssh-askpass"
          '')

        # ble.sh has to be loaded before anything that registers bash-preexec
        # hooks (starship, atuin) does, but after bash-completion (order 100) so
        # that it takes over the completion setup instead of fighting it. It
        # stays inert until it is attached at the very end.
        (lib.mkOrder 150
          /*
          bash
          */
          ''
            # A bash built without readline rejects ble.sh outright: it prints a
            # --noediting warning and defines none of the bleopt/ble-import
            # helpers, so every block below would error. `bind` only exists as a
            # builtin when readline is compiled in, which makes it a cheap test.
            # Reached in practice via `nix develop --command bash`, which resolves
            # stdenv's script bash rather than the login shell's.
            if type bind > /dev/null 2>&1; then
              source ${pkgs.blesh}/share/blesh/ble.sh --attach=none
            fi
          '')

        # ble.sh's own fzf integration replaces fzf's key-bindings.bash, so
        # programs.fzf.enableBashIntegration stays off. Ctrl-R belongs to Atuin.
        (lib.mkOrder 200
          /*
          bash
          */
          ''
            export FZF_CTRL_R_COMMAND=""
            if [[ -n ''${BLE_VERSION-} ]]; then
              ble-import -d integration/fzf-completion
              ble-import -d integration/fzf-key-bindings
            fi
          '')

        # Integrations that have to be in place before the other tools register
        # their hooks: bash-preexec (starship/atuin source it), zoxide and nix
        # completion. Deferred (-d) so nothing loads until attach.
        (lib.mkOrder 250
          /*
          bash
          */
          ''
            if [[ -n ''${BLE_VERSION-} ]]; then
              ble-import -d integration/bash-preexec
              ble-import -d integration/zoxide
              ble-import -d integration/nix-completion
            fi
          '')

        # Unmanaged user overrides, kept out of the generated dotfiles.
        (lib.mkOrder 500
          /*
          bash
          */
          ''
            [[ -f ~/.bashrc.local ]] && source ~/.bashrc.local
          '')

        # Autosuggestions, completion menu and syntax highlighting. Option and
        # module names are the ones shipped in blesh 0.4 (blerc.template and
        # $out/share/blesh/contrib/integration/*.bash).
        (lib.mkOrder 2500
          /*
          bash
          */
          ''
            if [[ -n ''${BLE_VERSION-} ]]; then
              # Autosuggestion (ghost text). Right accepts the whole suggestion;
              # `complete_auto_wordbreaks` controls the word-wise acceptance.
              bleopt complete_auto_complete=1
              bleopt complete_auto_history=1
              bleopt complete_auto_delay=100

              # Completion menu. Tab keeps normal completion; the menu is what
              # replaces readline's column output.
              bleopt complete_menu_style="align-nowrap"
              bleopt complete_menu_complete=1
              bleopt complete_menu_filter=1
              bleopt menu_align_min=4
              bleopt menu_align_max=20

              # Syntax highlighting (commands/args, plus filename and variable
              # resolution).
              bleopt highlight_syntax=1
              bleopt highlight_filename=1
              bleopt highlight_variable=1

              # -----------------------------------------------------------------
              # Faces, driven by the Matugen palette.
              #
              # These use kitty palette indices (the same reserved slots starship
              # and fzf use, emitted by the matugen kitty-colors.conf template) and
              # NOT hex colours, deliberately: the SGR sequences stay constant, so
              # when a wallpaper change rewrites colors.conf and the kitty hook
              # pushes it, every open shell repaints. A generated hex scheme would
              # only apply to shells started after the change -- ble.sh has no IPC
              # to re-source styles in a live one.
              #
              # Slots: 7 on_surface, 15 on_surface_variant, 8 surface_variant,
              # 245 outline_variant, and per accent the quartet
              # <accent>/<accent>_container/on_<accent>/on_<accent>_container
              #   primary   254 255 233 232
              #   secondary 252 253 235 234
              #   tertiary  250 251 237 236
              #   error     248 249 239 238
              # Container and on_* dark tones are used as *backgrounds* only; in a
              # dark scheme they are the dark roles and would be unreadable as text.
              # Slot 0 is `background` itself, so it never appears as a bg.

              # Ghost text and editor state.
              ble-face -s auto_complete fg=8,italic
              ble-face -s disabled fg=8
              ble-face -s overwrite_mode fg=0,bg=252
              ble-face -s prompt_status_line fg=15,bg=8
              ble-face -s vbell_erase bg=8

              # Selection and incremental search.
              ble-face -s region bg=253
              ble-face -s region_insert bg=253
              ble-face -s region_match fg=232,bg=255
              ble-face -s region_target fg=236,bg=251

              # Bash syntax.
              ble-face -s syntax_default none
              ble-face -s syntax_command fg=254
              ble-face -s syntax_varname fg=252
              ble-face -s syntax_quoted fg=250
              ble-face -s syntax_quotation fg=250
              ble-face -s syntax_escape fg=248
              ble-face -s syntax_expr fg=252
              ble-face -s syntax_error fg=0,bg=248
              ble-face -s syntax_param_expansion fg=252,bold
              ble-face -s syntax_function_name fg=250,bold
              ble-face -s syntax_comment fg=245,italic
              ble-face -s syntax_glob fg=250,bold
              ble-face -s syntax_brace fg=15
              ble-face -s syntax_tilde fg=250
              ble-face -s syntax_document fg=15,italic
              ble-face -s syntax_document_begin fg=15,italic,bold
              ble-face -s syntax_history_expansion fg=252,italic
              ble-face -s syntax_delimiter bold

              # Command classes and arguments.
              ble-face -s command_builtin fg=252
              ble-face -s command_builtin_dot fg=252,bold
              ble-face -s command_alias fg=250
              ble-face -s command_function fg=250,bold
              ble-face -s command_keyword fg=254,bold
              ble-face -s command_file fg=7
              ble-face -s command_directory fg=254,underline
              ble-face -s command_jobs fg=248,bold
              ble-face -s command_suffix fg=234,bg=253
              ble-face -s command_suffix_new fg=238,bg=249
              ble-face -s argument_option fg=252,italic
              ble-face -s argument_error fg=0,bg=248
              ble-face -s cmdinfo_cd_cdpath fg=254,bg=8

              # Filenames in the completion menu (ls-style colours).
              ble-face -s filename_directory fg=254,underline
              ble-face -s filename_directory_sticky fg=232,bg=255,underline
              ble-face -s filename_executable fg=252,bold,underline
              ble-face -s filename_link fg=250,underline
              ble-face -s filename_orphan fg=248,bold
              ble-face -s filename_warning fg=248,underline
              ble-face -s filename_url fg=254,underline
              ble-face -s filename_socket fg=234,bg=253
              ble-face -s filename_pipe fg=236,bg=251
              ble-face -s filename_block fg=238,bg=249
              ble-face -s filename_character fg=232,bg=255
              ble-face -s filename_setuid fg=238,bg=249,underline
              ble-face -s filename_setgid fg=236,bg=251,underline
              ble-face -s filename_other none
              ble-face -s filename_ls_colors none

              # Menu filter box.
              ble-face -s menu_filter_fixed bold
              ble-face -s menu_filter_input fg=232,bg=255

              # Variable-name states (highlight_variable).
              ble-face -s varname_array fg=252,bold
              ble-face -s varname_empty fg=245
              ble-face -s varname_export fg=252,bold
              ble-face -s varname_expr fg=252
              ble-face -s varname_hash fg=250
              ble-face -s varname_new fg=236,bg=251
              ble-face -s varname_number fg=252
              ble-face -s varname_readonly fg=252,bold
              ble-face -s varname_transform fg=250,bold
              ble-face -s varname_unset fg=0,bg=248
            fi
          '')

        # Attach last: atuin (order 1000), starship (1900) and zoxide (2000)
        # register their hooks before ble.sh takes over the line editor, so
        # their bash-preexec usage is absorbed by the integration above.
        (lib.mkOrder 3000
          /*
          bash
          */
          ''
            [[ ! ''${BLE_VERSION-} ]] || ble-attach
          '')

        # Drop home-manager's STARSHIP_CONFIG. Its starship module hardcodes
        # `sessionVariables.STARSHIP_CONFIG = cfg.configPath` and configPath is a
        # plain `types.str`, so there is no supported way to stop it being set.
        # The value is redundant anyway: it points at $XDG_CONFIG_HOME/starship.toml,
        # which is starship's own built-in default location.
        #
        # Worse than redundant, it is stale-proof against repair: hm-session-vars.sh
        # returns early once __HM_SESS_VARS_SOURCED is set, and that guard is
        # inherited, so a shell spawned inside an existing session can never
        # overwrite a value it merely inherited from its ancestors. Unsetting here
        # makes every bash shell self-correcting regardless of its lineage.
        (lib.mkOrder 3100
          /*
          bash
          */
          ''
            unset STARSHIP_CONFIG
          '')
      ];
    };

    # Also provides `blesh-share` for interactive use.
    home.packages = [pkgs.blesh];

    home.activation.bashrcLocal =
      lib.hm.dag.entryAfter ["writeBoundary"]
      /*
      bash
      */
      ''
        [ -f "$HOME/.bashrc.local" ] || touch "$HOME/.bashrc.local"
      '';

    # The ble.sh faces are palette-index based, so Matugen reaches them through
    # the kitty palette (see the faces block above); no template is involved.
  };
}
