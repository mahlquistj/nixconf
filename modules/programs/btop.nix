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
        # btop's config key is `color_theme`, NOT `theme` -- the binary has no
        # bare `theme` option at all, so a `theme = ...` setting is parsed and
        # silently ignored, leaving the TUI on "Default" even though a generated
        # theme file sits in themes/. (`programs.btop.theme` is home-manager's own
        # option and only accepts colours shipped with btop, hence `settings`.)
        color_theme = themeName;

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
