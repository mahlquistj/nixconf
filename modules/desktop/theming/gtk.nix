{self, ...}: {
  flake.homeModules.gtk = {
    config,
    pkgs,
    lib,
    ...
  }: let
    cfg = config.theme;
    isDark = cfg.colorScheme == "dark";
    isAuto = cfg.colorScheme == "auto";
  in {
    gtk = {
      enable = true;

      font = {
        name = lib.mkDefault config.theme.fonts.sansSerif.name;
        size = lib.mkDefault config.theme.fontSizes.normal;
      };

      theme = {
        package = lib.mkDefault pkgs.adw-gtk3;
        name = lib.mkDefault (
          if isDark
          then "adw-gtk3-dark"
          else "adw-gtk3"
        );
      };

      gtk3.extraCss = ''
        @import url("colors.css");
      '';

      gtk4.extraCss = ''
        @import url("colors.css");
      '';
    };

    dconf.settings."org/gnome/desktop/interface" = lib.mkIf (!isAuto) {
      color-scheme = lib.mkDefault (
        if isDark
        then "prefer-dark"
        else "prefer-light"
      );
    };

    theme.matugen.templates = {
      gtk3 = {
        input_path = "${./templates/gtk-colors.css}";
        output_path = "${config.xdg.configHome}/gtk-3.0/colors.css";
      };

      gtk4 = {
        input_path = "${./templates/gtk-colors.css}";
        output_path = "${config.xdg.configHome}/gtk-4.0/colors.css";
      };
    };
  };
}
