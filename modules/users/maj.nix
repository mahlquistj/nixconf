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
          home.username = "maj";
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
        theming

        # Desktop
        niri
        swaync
        swaylock

        # Terminal
        kitty
        bash
        starship
        atuin
        fzf
        yazi
        zoxide

        # AI
        pi
        ollama

        # Launcher
        vicinae

        # Programs
        discord
        git
        btop
        nodejs
        neovim
        spotify
        zed
        obisidian

        # Games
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
          bat
          fd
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
          # Random wallpaper script
          ".scripts/random-wallpaper.sh" = {
            source = ./maj/scripts/random-wallpaper.sh;
          };
        };

        pointerCursor = {
          enable = true;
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

      # The standalone homeConfigurations.maj builds its own package set, so
      # the license/unfree settings that nixosModules.maj gets from the system
      # have to be repeated here (JoyPixels is the one that trips first).
      nixpkgs.config = {
        allowUnfree = true;
        joypixels.acceptLicense = true;
      };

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
          {spawn-at-startup = ["skwd-helm" "random"];}
          # Add bar later on
        ];

        binds = {
          "Mod+Return".spawn = "kitty";
          "Mod+O".spawn = ["vicinae" "toggle"];
          "Mod+N".spawn = ["swaync-client" "-t"];
          "Mod+D".spawn = ["wayscriber" "--daemon-toggle"];
          "Mod+Escape".spawn = ["swaylock" "-f"];
          "Mod+Shift+P".spawn = ["skwd-wall-v2"];
          "Mod+P".spawn = ["~/.scripts/random-wallpaper.sh"];
        };
      };

      xdg.enable = true;

      home.stateVersion = "24.11";
    };
  };
}
