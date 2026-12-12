{inputs, ...}: {
  flake.homeModules.skwd-wall = {
    pkgs,
    lib,
    config,
    ...
  }: let
    packages =
      inputs.skwd-wall.packages.${pkgs.stdenv.hostPlatform.system};

    cfg = config.theme.skwd-wall;
  in {
    options.theme.skwd-wall = {
      enable = lib.mkEnableOption "Skwd-wall wallpaper management";

      package = lib.mkOption {
        type = lib.types.package;
        default = packages.default;
        description = "Skwd-wall package to use.";
      };

      steamworks.enable =
        lib.mkEnableOption "Steam Workshop integration";
    };

    config = lib.mkIf cfg.enable {
      home.packages =
        [cfg.package]
        ++ lib.optional cfg.steamworks.enable
        packages.skwd-deck-steamworks;

      systemd.user.services.skwd-walld = {
        Unit = {
          Description = "Skwd-wall control daemon";
          Conflicts = ["skwd-daemon.service"];
          After = ["graphical-session.target"];
          PartOf = ["graphical-session.target"];
        };

        Service = {
          ExecStart = "${cfg.package}/bin/skwd-walld";
          Restart = "on-failure";

          Environment = [
            "PATH=${lib.makeBinPath (
              [cfg.package]
              ++ lib.optional cfg.steamworks.enable
              packages.skwd-deck-steamworks
            )}"
          ];
        };

        Install.WantedBy = ["graphical-session.target"];
      };
    };
  };
}
