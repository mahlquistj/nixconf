{
  flake.homeModules.fonts = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.theme.fonts;

    fontType = lib.types.submodule {
      options = {
        package = lib.mkOption {
          type = lib.types.package;
          description = "Package providing the font.";
        };

        name = lib.mkOption {
          type = lib.types.nonEmptyStr;
          description = "Font family name.";
        };
      };
    };
  in {
    options.theme.fonts = {
      sansSerif = lib.mkOption {
        type = fontType;
        default = {
          package = pkgs.dejavu_fonts;
          name = "DejaVu Sans";
        };
      };

      serif = lib.mkOption {
        type = fontType;
        default = {
          package = pkgs.dejavu_fonts;
          name = "DejaVu Serif";
        };
      };

      monospace = lib.mkOption {
        type = fontType;
        default = {
          package = pkgs.dejavu_fonts;
          name = "DejaVu Sans Mono";
        };
      };

      terminal = lib.mkOption {
        type = fontType;
        default = cfg.monospace;
      };

      emoji = lib.mkOption {
        type = fontType;
        default = cfg.monospace;
      };
    };

    config = {
      home.packages = lib.unique [
        cfg.sansSerif.package
        cfg.serif.package
        cfg.monospace.package
        cfg.terminal.package
        cfg.emoji.package
      ];

      fonts.fontconfig = {
        # home-manager only; `useEmbeddedBitmaps` is a NixOS option and is not
        # available here (it belongs in the system fonts module).
        enable = true;

        defaultFonts = {
          sansSerif = [cfg.sansSerif.name];
          serif = [cfg.serif.name];
          monospace = [cfg.monospace.name];
          emoji = [cfg.emoji.name];
        };
      };
    };
  };
}
