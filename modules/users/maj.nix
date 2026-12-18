{
  self,
  inputs,
  ...
}: {
  flake = {
    nixosModules.maj = {
      config,
      pkgs,
      ...
    }: {
      users.users.maj = {
        isNormalUser = true;
        extraGroups = ["networkmanager" "wheel" "audio" "gamemode"];
        # Start the user's systemd instance (and therefore the ollama user
        # service) at boot, not just at login.
        linger = true;
      };

      nixpkgs.config.joypixels.acceptLicense = true;

      # home.stateVersion belongs to whoever instantiates the profile. hmModule is
      # a submodule, so the module and the sub-option go in one attrset.
      home-manager.users.maj = {
        imports = [self.homeModules.maj];
        home.stateVersion = config.system.stateVersion;
      };
    };

    homeModules.maj = {
      pkgs,
      config,
      lib,
      ...
    }: {
      imports = with self.homeModules; [
        theming

        # Desktop
        niri
        quickshell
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
        direnv
        comma
        octotype
        neovim
        spotify
        zed
        zen-browser
        obsidian
        nemo
      ];

      home = {
        packages = with pkgs; [
          jq
          playerctl
          ethtool
          dig
          wayscriber
          cava
          fastfetch
          bitwig-studio
          reaper
          whois
          openssl
          nettools
          unzip
          vhs
          vlc
          ripgrep
          obs-studio

          # udiskie spawns with --notify by default and shells out to
          # notify-send, so libnotify has to be present for USB-mount toasts.
          libnotify
          bat
          fd
          gcc
        ];

        sessionVariables = {
          PROTON_LOG_DIR = "/home/maj/";
          MOZ_ENABLE_WAYLAND = "1";
          GTK_CSD = "0";
          GTK_USE_PORTAL = "1";
          EDITOR = "nvim";
          VISUAL = "nvim";
          SUDO_EDITOR = "nvim";
          QS_ICON_THEME = "Papirus-Dark";

          # Doesn't actually work.. :((
          # LIBDISCORD_VIDEO_DENY_CODECS = "av1,h264";

          WAYSCRIBER_TRAY_FORCE_PIXMAP = "1";

          # Hint electron apps to use wayland
          NIXOS_OZONE_WL = "1";
          ELECTRON_OZONE_PLATFORM_HINT = "auto";
          GDK_SCALE = 1;
        };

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
          enable = true;
          gtk.enable = true;
          x11.enable = true;
          name = "phinger-cursors-light";
          package = pkgs.phinger-cursors;
          size = 24;
        };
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
          terminal = 12;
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

        matugen = {
          enable = true;

          # Steam millennium material theme matugen template
          templates.millennium = {
            source = ../templates/millennium-material.css;
            output_path = "${config.home.homeDirectory}/.steam/steam/millennium/themes/Material-Theme/css/main/colors/matugen.css";
          };
        };

        skwd-wall = {
          enable = true;
          drawing.enable = true;

          # Full skwd shader catalogue except the fade/wipe family (too plain to
          # be worth a random pick) and the `random` meta value. Timings are
          # chosen per character: sharp glitches stay short, simulations (sand)
          # and hand/ink reveals get room to finish. Use null for a shader to
          # keep skwd's own authored timing instead.
          #
          # NOTE: skwd validates transition.shader not at all, so a wrong id
          # silently degrades to a plain cut. `pixel` is a best-effort read of an
          # ambiguous string boundary in the binary; drop it if it ever cuts.
          transitions = {
            # Crop / geometry
            "circle-crop" = 1200;
            "crop-relay" = 1500;
            "crosswarp" = 1800;
            "puzzle-right" = 1600;
            "slat-turn" = 1200;

            # Paper / ink
            "ink-splash" = 2000;
            "inkwell-drop" = 2200;
            "paper-heart" = 2500;
            "photo-cutout" = 1800;
            "polka-dots-curtain" = 1800;

            # Sand simulations — slow enough to actually watch
            "sand-bloom" = 4000;
            "sand-donut" = 4000;
            "sand-galaxy" = 4200;
            "sand-globe" = 4000;
            "sand-helix" = 3800;
            "sand-maelstrom" = 4500;
            "sand-mobius" = 4000;
            "sand-tornado" = 3600;

            # Glitch / abstract
            "chromatic-bloom" = 1600;
            "colour-distance" = 1400;
            "crosshatch" = 1500;
            "directional" = 1100;
            "directional-scaled" = 1200;
            "glitch" = 900;
            "glitch-displace" = 1000;
            "heat-melt" = 2200;
            "morph" = 2200;
            "mosaic-tumble" = 1800;
            "parametric-glitch" = 1200;
            "perlin" = 1600;
            "pixel" = 900;
            "plasma-flow" = 2400;
            "smoke" = 2600;
            "squares" = 1300;
            "sunlit-arcade" = 2000;
            "voronoi-shatter" = 1900;
          };
        };
      };

      programs = {
        mangohud.settings = {
          no_display = true;
          toggle_hud = "Shift_R+F12";
          blacklist = lib.concatStringsSep "," [
            "discord-phoenix"
            "skwd-wall-v2"
          ];
        };
        bash.shellAliases = {
          # Navigation
          ".." = "cd ..";
          "..." = "cd ../..";

          # Program aliases
          top = "btop";
          sudo = "/run/wrappers/bin/sudo";
          icat = "kitten icat";

          # Nix
          # Name `bash` explicitly: a dev shell puts stdenv's non-interactive
          # bash (built without readline, so no `bind`/`complete` builtins) on
          # PATH ahead of the login shell's, which makes ble.sh refuse to attach
          # and leaves starship printing raw \\[\\] sequences.
          dev = "nix develop . --command ${pkgs.bashInteractive}/bin/bash";
          nrb = "/run/wrappers/bin/sudo nixos-rebuild switch --flake ~/nixconf#$(hostname)";
        };
      };

      gtk = {
        enable = true;
        iconTheme = {
          name = "Papirus-Dark";
          package = pkgs.papirus-icon-theme;
        };
      };

      xdg.mimeApps = {
        enable = true;
        defaultApplications = {
          "inode/directory" = ["nemo.desktop"];
          "application/x-gnome-saved-search" = ["nemo.desktop"];
          "text/html" = ["zen-beta.desktop"];
          "x-scheme-handler/http" = ["zen-beta.desktop"];
          "x-scheme-handler/https" = ["zen-beta.desktop"];
          "x-scheme-handler/about" = ["zen-beta.desktop"];
          "x-scheme-handler/unknown" = ["zen-beta.desktop"];
        };
      };

      # Niri additional settings
      wayland.windowManager.niri.settings = {
        # niri's schema is `input { keyboard { xkb { .. } } }`
        input.keyboard.xkb = {
          layout = "us";
          options = "compose:ralt";
        };

        _children = [
          {spawn-at-startup = ["swaync"];}
          {spawn-at-startup = ["udiskie"];}
          {spawn-at-startup = ["solaar" "-w" "hide" "-b" "symbolic"];}
          {spawn-at-startup = ["wayscriber" "-d"];}
          {spawn-at-startup = ["skwd-random-wallpaper"];}
          # Add bar later on
        ];

        binds = {
          "Mod+Return".spawn = "kitty";
          "Mod+O".spawn = ["vicinae" "toggle"];
          "Mod+N".spawn = ["swaync-client" "-t"];
          "Mod+D".spawn = ["wayscriber" "--daemon-toggle"];
          "Mod+Escape".spawn = ["swaylock" "-f"];
          "Mod+Shift+W".spawn = ["skwd-wall-v2"];
          "Mod+W".spawn = ["skwd-random-wallpaper"];
        };
      };

      xdg.enable = true;
    };
  };
}
