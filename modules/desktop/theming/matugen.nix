{
  flake.homeModules.matugen = {
    config,
    pkgs,
    lib,
    ...
  }: let
    toml = pkgs.formats.toml {};
    cfg = config.theme.matugen;
    applyColors = pkgs.writeShellScriptBin "apply-colors" ''
      set -euo pipefail

      mode="${config.theme.colorScheme}"

      if [ "$mode" = "auto" ]; then
        preference=$(${pkgs.glib}/bin/gsettings get \
          org.gnome.desktop.interface color-scheme)

        if [ "$preference" = "'prefer-dark'" ]; then
          mode="dark"
        else
          mode="light"
        fi
      fi

      exec ${lib.getExe pkgs.matugen} image "$1" --mode "$mode"
    '';
  in {
    options.theme.matugen = {
      enable = lib.mkEnableOption "Dynamic Matugen colours";

      templates = lib.mkOption {
        type = lib.types.attrsOf toml.type;
        default = {};
        description = "Templates registered for Matugen colour generation.";
      };

      applyColors = lib.mkOption {
        type = lib.types.package;
        readOnly = true;
        description = "Script for applying wallpaper-derived colours.";
      };
    };

    config = lib.mkIf cfg.enable {
      home.packages = [pkgs.matugen];

      theme.matguen.applyColors = applyColors;

      xdg.configFile."matugen/config.toml".source = toml.generate "matugen-config.toml" {
        config = {};
        templates = config.theme.matugen.templates;
      };
    };
  };
}
