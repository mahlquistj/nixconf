{self, ...}: {
  flake.homeModules.qt = {
    config,
    lib,
    ...
  }: let
    cfg = config.theme;

    mkQtSettings = version: {
      Appearance = {
        style = lib.mkDefault "Fusion";
        custom_palette = true;

        color_scheme_path = "${config.xdg.configHome}/${version}/colors/matugen.conf";

        standard_dialogs = "xdgdesktopportal";
      };

      Fonts = {
        general =
          lib.mkDefault
          ''"${cfg.fonts.sansSerif.name},${toString cfg.fontSizes.normal}"'';

        fixed =
          lib.mkDefault
          ''"${cfg.fonts.monospace.name},${toString cfg.fontSizes.normal}"'';
      };
    };
  in {
    qt = {
      enable = true;

      platformTheme.name = "qtct";

      qt5ctSettings = mkQtSettings "qt5ct";
      qt6ctSettings = mkQtSettings "qt6ct";
    };

    theme.matugen.templates = {
      qt5ct = {
        input_path = "${./templates/qtct-colors.conf}";
        output_path = "${config.xdg.configHome}/qt5ct/colors/matugen.conf";
      };

      qt6ct = {
        input_path = "${./templates/qtct-colors.conf}";
        output_path = "${config.xdg.configHome}/qt6ct/colors/matugen.conf";
      };
    };
  };
}
