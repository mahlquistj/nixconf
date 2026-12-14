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

  in {
    programs.starship = {
      enable = true;
      package = pkgs.starship;

      settings = {
        palette = "dynamic";

        # These are 256-colour palette INDICES, not hex values. starship emits
        # SGR 38;5;n / 48;5;n for them, so kitty resolves the colour at draw time:
        # rewriting ~/.config/kitty/colors.conf recolours the whole scrollback,
        # including prompts that are already on screen. That removes the need for a
        # generated config file entirely - the numbers below never change, only the
        # colours behind them. The upstream kitty template reserves slots 232-255
        # for this ("Starship Prompt Bubbles").
        #
        # Where the old Matugen template had no matching role, the nearest neutral
        # slot is used and marked. success/warning stay literal hex because the
        # hardcoded them here before too, so they never tracked the scheme.
        palettes.dynamic = {
          segment_bg = "8"; # surface_variant (surface_container_high has no slot)
          # RULE: no `bg:` style may resolve to kitty color0 -- it is the same
          # value as `background`, so a cell painted with it is indistinguishable
          # from the window itself. color0 is fine as a foreground.
          #
          # Icon chip: on_secondary. Dark and nearly neutral, and it sits between
          # surface (the window) and surface_variant (segment body), which is the
          # layering the old surface_container_low gave. CAVEAT: on_* roles invert
          # with the scheme, so if theme.colorScheme ever becomes light/auto this
          # turns near-white -- the mode-robust answer is a vendored kitty template
          # that emits surface_container_low into a free slot.
          icon_bg = "235";
          text = "7"; # on_surface
          muted = "15"; # on_surface_variant (outline has no slot, reads lighter)

          primary = "254";
          on_primary = "233";

          secondary = "252";
          on_secondary = "235";

          tertiary = "250";
          on_tertiary = "237";

          error = "248";
          on_error = "239";

          info = "254"; # primary
          accent_fg = "233"; # on_primary, as the template resolved it

          success = "#A5D6A7";
          on_success = "#28452D";

          warning = "#FFCC80";
          on_warning = "#59401B";
        };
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
