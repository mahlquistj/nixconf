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

      shellAliases = {
        # Navigation
        ".." = "cd ..";
        "..." = "cd ../..";

        # Program aliases
        top = "btop";
        sudo = "/run/wrappers/bin/sudo";

        # Development
        dev = "nix develop . --command bash";

        # The old alias interpolated `sysOptions.name`; the flake attribute is
        # the host name without the "maj-" prefix (maj-desktop -> desktop).
        nrb = "/run/wrappers/bin/sudo nixos-rebuild switch --flake ~/nixconf#$(hostname)";
      };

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
            source ${pkgs.blesh}/share/blesh/ble.sh --attach=none
          '')

        # ble.sh's own fzf integration replaces fzf's key-bindings.bash, so
        # programs.fzf.enableBashIntegration stays off. Ctrl-R belongs to Atuin.
        (lib.mkOrder 200
          /*
          bash
          */
          ''
            export FZF_CTRL_R_COMMAND=""
            ble-import -d integration/fzf-completion
            ble-import -d integration/fzf-key-bindings
          '')

        # Integrations that have to be in place before the other tools register
        # their hooks: bash-preexec (starship/atuin source it), zoxide and nix
        # completion. Deferred (-d) so nothing loads until attach.
        (lib.mkOrder 250
          /*
          bash
          */
          ''
            ble-import -d integration/bash-preexec
            ble-import -d integration/zoxide
            ble-import -d integration/nix-completion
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

    # MATUGEN MISSING - the auto-complete face (ble-face auto_complete) and the
    # syntax-highlighting faces can be driven from the Matugen palette.
  };
}
