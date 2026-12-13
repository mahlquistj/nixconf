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

          # MATUGEN MISSING - Catppuccin theme name kept from the old config;
          # this has to become a Matugen-derived Zed theme.
          dark = lib.mkDefault "Catppuccin Mocha";
        };
      };
    };
  };
}
