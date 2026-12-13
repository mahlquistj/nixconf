{
  flake.homeModules.btop = {
    config,
    lib,
    ...
  }: let
    themeName = "matugen";
  in {
    programs.btop = {
      enable = true;

      settings = {
        # `programs.btop.theme` only accepts colours shipped by btop itself, so
        # the Matugen-generated theme is selected through `settings` instead.
        theme = themeName;

        theme_background = false;
        rounded_corners = true;
        vim_keys = true;
        shown_boxes = "proc cpu mem net gpu0";
        update_ms = "2000";
      };
    };

    theme.matugen.templates.btop = {
      upstream = "btop.theme";
      output_path = "${config.xdg.configHome}/btop/themes/${themeName}.theme";
    };
  };
}
