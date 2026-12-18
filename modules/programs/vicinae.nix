{inputs, ...}: {
  flake.homeModules.vicinae = {
    config,
    options,
    pkgs,
    lib,
    ...
  }: let
    vicinaePkg = config.programs.vicinae.package;

    vicinae-native-host =
      pkgs.writeTextDir
      "lib/mozilla/native-messaging-hosts/com.vicinae.vicinae.json"
      (builtins.toJSON {
        name = "com.vicinae.vicinae";
        description = "Vicinae Native Messaging Host";
        path = "${vicinaePkg}/libexec/vicinae/vicinae-browser-link";
        type = "stdio";
        allowed_extensions = ["firefox@vicinae.com"];
      });
  in {
    config = lib.mkMerge [
      # Enable zen messaging host if zen browser is enabled
      (lib.optionalAttrs (options ? programs.zen-browser.enable) {
        programs.zen-browser.nativeMessagingHosts = lib.mkIf config.programs.zen-browser.enable [
          vicinae-native-host
        ];
      })

      {
        # Own this path outright: vicinae's upstream module declares the
        # same file, and every package bump changes the manifest's store
        # path. force = true keeps activation from aborting with
        # "would be clobbered" if hm loses track of the previous generation.
        home.file.".mozilla/native-messaging-hosts/com.vicinae.vicinae.json" = lib.mkForce {
          source = "${vicinae-native-host}/lib/mozilla/native-messaging-hosts/com.vicinae.vicinae.json";
          force = true;
        };

        programs.vicinae = {
          enable = true;

          systemd = {
            enable = true;
            autoStart = true;
          };

          settings = {
            telemetry.system_info = false;

            escape_key_behaviour = "close_window";
            pop_on_backspace = true;
            close_on_focus_loss = true;
            consider_preedit = true;
            pop_to_root_on_close = false;
            favicon_service = "twenty";

            font.normal = {
              size = lib.mkDefault config.theme.fontSizes.normal;
              family = lib.mkDefault config.theme.fonts.sansSerif.name;
            };

            theme.dark.icon_theme = "auto";

            launcher_window = {
              opacity = lib.mkDefault config.theme.opacity.launcher;

              compact_mode.enabled = true;

              layer_shell = {
                enabled = true;
                keyboard_interactivity = "on_demand";
                layer = "top";
              };
            };

            pixmap_cache_mb = 100;

            keybinds = {
              open-search-filter = "control+F";
            };

            favorites = [
              "clipboard:history"
            ];
          };

          extensions = with inputs.vicinae-extensions.packages.${pkgs.stdenv.hostPlatform.system}; [
            nix
            wifi-commander
            niri
            github
            protondb-search
          ];
        };

        systemd.user.services.vicinae.Service.Environment = [
          "USE_LAYER_SHELL=1"
        ];
      }
    ];
  };
}
