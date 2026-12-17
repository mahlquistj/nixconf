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
      # usage: apply-colors <image> [dark|light|day|night]
      #
      # The wallpaper daemon decides the mode and passes it in. Nothing here reads
      # a preference back, because that preference is this script's own output -
      # reading it would be a loop. With no argument the Nix-time theme.colorScheme
      # is used; "auto" then means "nobody told me" and is an error.
      set -euo pipefail

      image="''${1:-}"
      mode="''${2:-${config.theme.colorScheme}}"

      if [ -z "$image" ]; then
        echo "usage: apply-colors <image> [mode]" >&2
        exit 2
      fi

      # Accept skwd's day/night vocabulary as well as matugen's own.
      case "$mode" in
        dark | night) mode="dark" ;;
        light | day) mode="light" ;;
        *)
          echo "apply-colors: unsupported colour mode '$mode'" >&2
          exit 2
          ;;
      esac

      # Publish the resolved preference for GTK/libadwaita applications. dconf is
      # schema-less, so unlike gsettings this needs no compiled schemas; it only
      # needs programs.dconf.enable on NixOS.
      ${lib.getExe pkgs.dconf} write /org/gnome/desktop/interface/color-scheme \
        "'prefer-$mode'" || true

      # Hand the resolved inputs to template post-hooks. Matugen invokes them with
      # no arguments at all, so the environment is the only channel by which a hook
      # can learn which wallpaper the palette came from (login-greeter needs it to
      # stage the image alongside the colours).
      export APPLY_COLORS_IMAGE="$image"
      export APPLY_COLORS_MODE="$mode"

      # `--prefer` is not optional for a headless run: with several dominant colours
      # matugen tries to ask, and without a terminal it dies with "Multiple source
      # colors found, no preference was inputted, and a terminal was not detected"
      # — which is every invocation from the wallpaper daemon. Saturation keeps the
      # accent colourful instead of choosing the darkest pixel.
      exec ${lib.getExe pkgs.matugen} image "$image" --mode "$mode" --prefer=saturation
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
          then
            # copyPathToStore, not `toString`: a path literal inside a flake
            # resolves to a location *inside the flake's own source snapshot*
            # (/nix/store/<hash>-source/modules/templates/...). For a dirty tree
            # that snapshot is hashed lazily and is only placed in the store if
            # some derivation actually copies from it. Nothing does here -- the
            # path is baked into config.toml as a plain string -- so at runtime
            # matugen finds the input missing, skips the template and then ABORTS
            # the whole run, which takes every other app's colours down with it.
            # A derivation output is a real build input, so it is always present.
            "${pkgs.copyPathToStore template.source}"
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

      customColors = lib.mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = {};
        example = { success = "#2E7D32"; };
        description = ''
          Extra colour roles (`[config.custom_colors]`). Matugen derives the
          full Material 3 family for each one (`on_<name>`, `<name>_container`,
          `on_<name>_container`, fixed variants), harmonised with the wallpaper
          like the built-in roles, and templates address them as
          `colors.<name>.default.hex` (plus `colors.<name>_source` for the raw
          hue). Useful for semantics M3 never defined, e.g. success.
        '';
      };

      applyColors = lib.mkOption {
        type = lib.types.package;
        readOnly = true;
        description = "Script for applying wallpaper-derived colours.";
      };
    };

    config = lib.mkIf cfg.enable {
      # The script belongs in the profile too: re-theming by hand
      # (`apply-colors <wallpaper> dark`) is the only way to pick up a palette
      # change without waiting for the daemon to rotate.
      home.packages = [pkgs.matugen applyColors];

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
        # The empty [config] table must stay: matugen rejects configs without
        # it (json2x renders `config = {}` as `[config]`, as before).
        config = lib.optionalAttrs (cfg.customColors != {}) {
          custom_colors = cfg.customColors;
        };

        templates = lib.mapAttrs resolveTemplate cfg.templates;
      };
    };
  };
}
