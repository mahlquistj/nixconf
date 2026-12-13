{
  flake.homeModules.starship = {
    config,
    pkgs,
    lib,
    ...
  }: let
    multiline = builtins.replaceStrings ["\n"] [""];

    # The old config used `sysOptions.user` here.
    user =
      if config.home.username == null
      then ""
      else config.home.username;

    toml = pkgs.formats.toml {};

    dynamicColors = config.theme.matugen.enable;

    palettePath = "${config.xdg.configHome}/starship/palette.toml";

    generatedConfig = "${config.xdg.configHome}/starship/generated.toml";

    mergeConfig = pkgs.writeShellScript "starship-merge-config" ''
      set -euo pipefail

      mkdir -p "${config.xdg.configHome}/starship"

      tmp=$(mktemp "${generatedConfig}.XXXXXX")

      cat "${config.xdg.configHome}/starship.toml" > "$tmp"

      if [ -f "${palettePath}" ]; then
        printf '\n' >> "$tmp"
        cat "${palettePath}" >> "$tmp"
      fi

      mv "$tmp" "${generatedConfig}"
    '';
  in {
    theme.matugen.templates.starship = {
      source = ../templates/starship.toml;
      output_path = palettePath;
      post_hook = "${mergeConfig}";
    };

    home.sessionVariables = lib.mkIf dynamicColors {
      # The home-manager starship module also sets STARSHIP_CONFIG (to
      # cfg.configPath), so this has to win over it.
      STARSHIP_CONFIG = lib.mkForce generatedConfig;
    };

    home.activation.starshipConfig = lib.mkIf dynamicColors (
      lib.hm.dag.entryAfter ["linkGeneration"] ''
        run ${mergeConfig}
      ''
    );

    programs.starship = {
      enable = true;
      package = pkgs.starship;

      settings = {
        palette = "dynamic";
        line_break.disabled = false;
        add_newline = true;
        fill.symbol = " ";

        format = multiline ''
          [╭](fg:segment_bg)
          $nix_shell
          $username
          $directory
          $git_branch
          $git_status
          $rust
          $perl
          $php
          $python
          $terraform
          $fill
          $cmd_duration
          $time
          $line_break
          [╰](fg:segment_bg)
          $character
        '';

        nix_shell = {
          format = multiline ''
            [](fg:icon_bg)
            [$symbol](bg:icon_bg fg:primary)
            [](fg:icon_bg)
            [─](fg:segment_bg)
          '';
          symbol = "";
        };

        username = {
          format = multiline ''
            [](fg:tertiary)
            [$user](bg:tertiary fg:accent_fg)
            [](fg:tertiary)
          '';
          show_always = true;
          style_user = "bg:tertiary fg:accent_fg";
          style_root = "bg:error fg:accent_fg";
          aliases = {
            ${user} = "";
            root = "";
          };
        };

        directory = {
          truncation_symbol = "..";
          read_only = " ";
          home_symbol = "";

          style = "bg:segment_bg";
          read_only_style = "bg:segment_bg fg:error";
          before_repo_root_style = "none";
          repo_root_style = "none";
          format = multiline ''
            [─](fg:segment_bg)
            [](fg:secondary)
            [](bg:secondary fg:accent_fg)
            [](fg:secondary bg:segment_bg)
            [ $path]($style)
            [$read_only]($read_only_style)
            [](fg:segment_bg)
          '';
          repo_root_format = multiline ''
            [─](fg:segment_bg)
            [](fg:secondary)
            [](bg:secondary fg:accent_fg)
            [](fg:secondary bg:segment_bg)
            [ $repo_root$path]($style)
            [$read_only]($read_only_style)
            [](fg:segment_bg)
          '';
        };

        git_branch = {
          symbol = "";
          format = multiline ''
            [─](fg:segment_bg)
            [](fg:success)
            [$symbol $branch(:$remote_branch)](fg:accent_fg bg:success)
            [](fg:success bg:segment_bg)
          '';
        };

        git_status = {
          conflicted = " [](fg:error bg:segment_bg)";
          ahead = " [](fg:info bg:segment_bg)";
          behind = " [](fg:tertiary bg:segment_bg)";
          diverged = " [](fg:warning bg:segment_bg)";
          up_to_date = "[ ](bold fg:success bg:segment_bg)";
          untracked = " [](fg:muted bg:segment_bg)";
          stashed = " [](fg:secondary bg:segment_bg)";
          modified = " [](fg:warning bg:segment_bg)";
          staged = "[ +$count](fg:success bg:segment_bg)";
          renamed = " [](fg:primary bg:segment_bg)";
          deleted = " [](fg:error bg:segment_bg)";

          format = multiline ''
            [$conflicted$stashed$deleted$renamed$modified$typechanged$untracked$staged$ahead_behind](bg:segment_bg)
            [](fg:segment_bg)
          '';
        };

        rust = {
          symbol = "";
          format = multiline ''
            [─](fg:segment_bg)
            [](fg:icon_bg)
            [$symbol](bg:icon_bg fg:tertiary)
            [](fg:icon_bg bg:segment_bg)
            [ $version](bg:segment_bg)
            [](fg:segment_bg)
          '';
        };

        perl = {
          symbol = "";
          format = multiline ''
            [─](fg:segment_bg)
            [](fg:icon_bg)
            [$symbol](bg:icon_bg fg:info)
            [](fg:icon_bg bg:segment_bg)
            [ $version](bg:segment_bg)
            [](fg:segment_bg)
          '';
        };

        php = {
          symbol = "";
          format = multiline ''
            [─](fg:segment_bg)
            [](fg:icon_bg)
            [$symbol](bg:icon_bg fg:secondary)
            [](fg:icon_bg bg:segment_bg)
            [ $version](bg:segment_bg)
            [](fg:segment_bg)
          '';
        };

        python = {
          symbol = "";
          format = multiline ''
            [─](fg:segment_bg)
            [](fg:icon_bg)
            [$symbol](bg:icon_bg fg:primary)
            [](fg:icon_bg bg:segment_bg)
            [ $pyenv_prefix$version(\($virtualenv\))](bg:segment_bg)
            [](fg:segment_bg)
          '';
          pyenv_prefix = "pyenv-";
        };

        cmd_duration = {
          format = multiline ''
            [](fg:warning)
            [󱐋](bold fg:accent_fg bg:warning)
            [](fg:warning bg:segment_bg)
            [ $duration](bg:segment_bg)
            [─](fg:segment_bg)
          '';
        };

        time = {
          disabled = false;
          format = multiline ''
            [](fg:primary)
            [](fg:accent_fg bg:primary)
            [](fg:primary bg:segment_bg)
            [ $time](bg:segment_bg)
            [ ](fg:segment_bg)
          '';
        };

        character = {
          success_symbol = "[❯](bold fg:success)";
          error_symbol = "[](bold fg:error)";
          vimcmd_symbol = "[❮](bold fg:success)";
          vimcmd_replace_one_symbol = "[❮](bold fg:warning)";
          vimcmd_replace_symbol = "[❮](bold fg:warning)";
          vimcmd_visual_symbol = "[❮](bold fg:secondary)";
        };
      };
    };
  };
}
