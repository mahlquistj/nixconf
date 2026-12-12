{
  self,
  inputs,
  ...
}: {
  flake = {
    homeConfigurations.maj = inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = import inputs.nixpkgs {system = "x86_64-linux";};
      modules = [
        self.homeModules.maj
        {
          home.uername = "maj";
          home.homeDirectory = "/home/maj";
        }
      ];
    };

    nixosModules.maj = {pkgs, ...}: {
      users.users.maj = {
        isNormalUser = true;
        extraGroups = ["networkmanager" "wheel"];
      };

      nixpkgs.config.joypixels.acceptLicense = true;

      home-manager.users.maj = self.homeModules.maj;
    };

    homeModules.maj = {pkgs, ...}: {
      imports = with self.homeModules; [
        niri
        theming

        # Terminal
        kitty

        star-citizen
        gaming
      ];

      home = {
        packages = with pkgs; [
          jq
          playerctl
          ethtool
          dig
          wayscriber
          udiskie
        ];

        file = {
          # Cursors
          ".icons/" = {
            source = ../../media/.icons;
            recursive = true;
          };
          # Wallpapers
          "Pictures/Wallpapers/" = {
            source = ../../media/wallpaper;
            recursive = true;
          };
          # Profile picture for SDDM
          ".face.icon" = {
            source = ../../media/.face.icon;
          };
        };

        pointerCursor = {
          gtk.enable = true;
          x11.enable = true;
          name = "phinger-cursors-light";
          package = pkgs.phinger-cursors;
          size = 24;
        };
      };

      services = {
      };

      programs = {
      };

      theme = {
        fonts = {
          sansSerif = {
            package = pkgs.google-fonts.override {
              fonts = ["Google Sans"];
            };
            name = "Google Sans";
          };

          monospace = {
            package = pkgs.google-fonts.override {
              fonts = ["Source Code Pro"];
            };
            name = "Source Code Pro";
          };

          terminal = {
            package = pkgs.nerd-fonts.sauce-code-pro;
            name = "SauceCodePro Nerd Font Mono";
          };

          emoji = {
            package = pkgs.joypixels;
            name = "JoyPixels";
          };
        };

        fontSizes = {
          small = 10;
          normal = 12;
          large = 16;
          terminal = 14;
        };

        opacity = {
          default = 0.95;
          terminal = 0.80;
          launcher = 0.80;
        };

        cornerRadius = 10;
        gaps = 6;
        borderWidth = 2;

        colorScheme = "dark";

        matugen.enable = true;
      };

      gtk.iconTheme = {name = "Papirus-Dark";};

      # Niri additional settings
      wayland.windowManager.niri.settings = {
        keyboard.xkb = {
          layout = "us";
          options = "compose:ralt";
        };

        _children = [
          {spawn-at-startup = ["swaync"];}
          {spawn-at-startup = ["udiskie"];}
          {spawn-at-startup = ["solaar" "-w" "hide"];}
          {spawn-at-startup = ["wayscriber" "-d"];}
          # Add bar later on
        ];

        binds = {
          "Mod+Return".spawn = "kitty";
          "Mod+O".spawn = ["vicinae" "toggle"];
          "Mod+N".spawn = ["swaync-client" "-t"];
          "Mod+D".spawn = ["wayscriber" "--daemon-toggle"];
          "Mod+Escape".spawn = ["swaylock" "-f"];
        };
      };

      xdg.enable = true;

      home.stateversion = "24.11";
    };
  };
}
