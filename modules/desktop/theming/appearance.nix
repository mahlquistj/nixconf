{
  flake.homeModules.appearance = {
    config,
    lib,
    ...
  }: let
    cfg = config.theme;

    mkOpacity = default:
      lib.mkOption {
        type = lib.types.numbers.between 0 1;
        inherit default;
      };

    mkDimension = default:
      lib.mkOption {
        type = lib.types.ints.unsigned;
        inherit default;
      };
  in {
    options.theme = {
      opacity = {
        default = mkOpacity 1.0;
        terminal = mkOpacity cfg.opacity.default;
        launcher = mkOpacity cfg.opacity.default;
        window = mkOpacity cfg.opacity.default;
      };

      cornerRadius = mkDimension 0;
      gaps = mkDimension 8;
      borderWidth = mkDimension 2;

      colorScheme = lib.mkOption {
        type = lib.types.enum ["auto" "light" "dark"];
        default = "auto";
        description = "Preferred desktop colour scheme.";
      };
    };
  };
}
