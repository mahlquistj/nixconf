{
  flake.homeModules.zed = {
    config,
    lib,
    ...
  }: {
    programs.zed-editor = {
      enable = true;

      userSettings = {
        buffer_font_family = lib.mkDefault config.theme.fonts.terminal.name;

        lsp.rust-analyzer.binary.path_lookup = true;

        terminal.font_family = lib.mkDefault config.theme.fonts.terminal.name;

        relative_line_numbers = true;
        vim_mode = true;

        theme = {
          # `theme.mode` follows the palette source, but Zed only knows about
          # light/dark/system, so "auto" is mapped onto "system".
          mode = lib.mkDefault (
            {
              auto = "system";
              light = "light";
              dark = "dark";
            }
            .${config.theme.colorScheme}
          );

          # Both names are declared by the generated theme pack: the upstream
          # template emits a pack called "Matugen" containing "Matugen Dark"
          # and "Matugen Light".
          dark = lib.mkDefault "Matugen Dark";
          light = lib.mkDefault "Matugen Light";
        };
      };
    };

    # Zed loads user themes from ~/.config/zed/themes. matugen creates the
    # parent directory on demand, and Zed rescans that directory when the window
    # regains focus, so the palette follows the wallpaper without a restart.
    theme.matugen.templates.zed = {
      upstream = "zed-colors.json";
      output_path = "${config.xdg.configHome}/zed/themes/matugen.json";
    };
  };
}
