{
  flake.homeModules.fontSizes = {lib, ...}: {
    options.theme.fontSizes = {
      small = lib.mkOption {
        type = lib.types.numbers.positive;
        default = 10;
      };

      normal = lib.mkOption {
        type = lib.types.numbers.positive;
        default = 12;
      };

      large = lib.mkOption {
        type = lib.types.numbers.positive;
        default = 16;
      };

      terminal = lib.mkOption {
        type = lib.types.numbers.positive;
        description = "Terminal font size";
      };
    };
  };
}
