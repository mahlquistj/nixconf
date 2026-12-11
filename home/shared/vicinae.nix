{
  pkgs,
  inputs,
  ...
}: let
  vicinaePkg = pkgs.vicinae;

  # nixpkgs' vicinae does not ship the native messaging manifest in its output
  # (only the flake's own package does); upstream instead writes it to
  # ~/.mozilla|~/.zen/native-messaging-hosts at server startup, which requires
  # those dirs to exist. Declare it so the browser integration works from a
  # fresh profile. Values match upstream CMakeLists.txt
  # (NATIVE_MESSAGING_HOST / FIREFOX_EXTENSION_ID).
  vicinae-native-host = pkgs.writeTextDir "lib/mozilla/native-messaging-hosts/com.vicinae.vicinae.json" (builtins.toJSON {
    name = "com.vicinae.vicinae";
    description = "Vicinae Native Messaging Host";
    path = "${vicinaePkg}/libexec/vicinae/vicinae-browser-link";
    type = "stdio";
    allowed_extensions = ["firefox@vicinae.com"];
  });
in {
  catppuccin.vicinae.enable = true;

  # `services.vicinae.enableFirefoxIntegration` only wires programs.firefox; the
  # Zen wrapper (and its native host list) is separate.
  programs.zen-browser.nativeMessagingHosts = [vicinae-native-host];

  services.vicinae = {
    enable = true;
    package = vicinaePkg;
    systemd = {
      enable = true;
      autoStart = true;
      environment = {
        USE_LAYER_SHELL = 1;
      };
    };

    settings = {
      telemetry.system_info = false;

      escape_key_behaviour = "close_window";
      pop_on_backspace = true;
      close_on_focus_loss = true;
      consider_preedit = true;
      pop_to_root_on_close = false;
      favicon_service = "twenty";

      font = {
        normal = {
          size = 12;
          family = "Sauce Code Pro";
        };
      };

      theme = {
        dark = {
          name = "catppuccin-mocha";
          icon_theme = "auto";
        };
      };

      launcher_window = {
        opacity = 0.80;

        compact_mode.enabled = true;

        # client_side_decorations = {
        # enabled = false;
        # };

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
      # Removed cause it fails on the main branch of the vicinae-extension repo
      # bluetooth
      nix
      wifi-commander
      niri
      github
      protondb-search
    ];
  };
}
