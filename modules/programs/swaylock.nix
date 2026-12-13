{
  flake.homeModules.swaylock = {
    config,
    lib,
    ...
  }: let
    cfg = config.theme.lockscreen;
  in {
    options.theme.lockscreen = {
      wallpaper = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        # The old config resolved this as
        # "${wallpapers}/${sysOptions.wallpaper}.png" with sysOptions.wallpaper
        # defaulting to "1920x1080"; this uses the desktop's primary output
        # resolution instead.
        default = "${../../media/wallpaper}/3440x1440.png";
        example = lib.literalExpression "\"${../../media/wallpaper}/1920x1080.png\"";
        description = "Lock screen background image; null disables the image.";
      };
    };

    config.programs.swaylock = {
      enable = true;

      settings = lib.optionalAttrs (cfg.wallpaper != null) {
        image = lib.mkDefault cfg.wallpaper;
      };
    };
  };
}
