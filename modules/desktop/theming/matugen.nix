{inputs, ...}: {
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

    templateType = lib.types.submodule {
      options = {
        upstream = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Template filename from matugen-themes.";
        };

        source = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          description = "Custom local template.";
        };

        output_path = lib.mkOption {
          type = lib.types.str;
          description = "Destination of the generated template.";
        };

        post_hook = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "Command executed after generation.";
        };
      };
    };

    resolveTemplate = name: template:
      {
        input_path =
          if template.source != null
          then toString template.source
          else "${inputs.matugen-themes}/templates/${template.upstream}";

        inherit (template) output_path;
      }
      // lib.optionalAttrs (template.post_hook != "") {
        inherit (template) post_hook;
      };
  in {
    options.theme.matugen = {
      enable = lib.mkEnableOption "Dynamic Matugen colours";

      templates = lib.mkOption {
        type = lib.types.attrsOf templateType;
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

      theme.matugen.applyColors = applyColors;

      assertions =
        lib.mapAttrsToList (name: template: {
          assertion =
            (template.upstream != null)
            != (template.source != null);

          message = ''
            Matugen template ${name} must define exactly one
            of upstream or source.
          '';
        })
        cfg.templates;

      xdg.configFile."matugen/config.toml".source = toml.generate "matugen-config.toml" {
        config = {};

        templates = lib.mapAttrs resolveTemplate cfg.templates;
      };
    };
  };
}
