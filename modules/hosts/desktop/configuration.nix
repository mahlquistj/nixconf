{
  self,
  inputs,
  ...
}: let
  # maj's session on THIS host, assembled once. Both consumers below take this
  # exact list — the NixOS-attached profile (`home-manager.users.maj`) and the
  # standalone `homeConfigurations.maj` — because the two otherwise drift: the
  # game modules ended up in the standalone list only, so `nixos-rebuild` built
  # a desktop whose session had no Steam, MangoHud or gamescope.
  #
  # `self.homeModules.maj` is not here; `nixosModules.maj` already layers it
  # onto the NixOS profile, and the standalone build lists it explicitly.
  # A host that must not be a gaming machine drops `games` here and
  # `nixosModules.gaming` / `star-citizen-kernel-options` in the imports above.
  profileModules = with self.homeModules; [
    desktop
    games
  ];
in {
  flake = {
    nixosConfigurations.desktop = inputs.nixpkgs.lib.nixosSystem {
      modules = [
        self.nixosModules.desktop
        self.nixosModules.myHomeManager
      ];
    };

    nixosModules.desktop = {
      pkgs,
      lib,
      ...
    }: {
      imports = with self.nixosModules; [
        ./hardware-configuration.nix
        base
        nix-ld
        systemd-boot

        # Hardware
        radeon9070xt # GPU
        scarlett2i2 # Audio interface
        mxMaster4
        moonlander
        xbox360receiver # Kernel patch for unofficial reciever
        yubikey
        audio
        bluetooth

        # Window manager
        niri

        # Login screen (greetd + noctalia-greeter)
        login

        # Services
        udisks2

        # Gaming stuff
        star-citizen-kernel-options
        gaming

        # User(s)
        maj
      ];

      environment.systemPackages = with pkgs; [
        ffmpeg
        wl-clipboard
      ];

      # The greeter composites its own outputs, so it needs this host's layout
      # spelled out again — the niri arrangement lives on the home side
      # (`homeModules.desktop`) and cannot be read from here. Positions match the
      # DP-4 offset in that module; `refresh_rate` keeps the ultrawide at 144 Hz
      # before login instead of dropping to the driver default.
      my.login = {
        enable = true;
        output = {
          layout = "DP-3:0,0; DP-4:440,1440";
          scales = "DP-3:1; DP-4:1";
        };
        settings.output.refresh_rate = "DP-3:144; DP-4:60";
      };

      # Layer this host's session modules onto the shared user profile.
      home-manager.users.maj.imports = profileModules;

      networking.hostName = "maj-desktop";
      location.provider = "geoclue2";

      # Pinned to when this host was first installed; the home-manager profile
      # inherits it through nixosModules.maj, so changing it here shifts the
      # option defaults applied to the user session too.
      system.stateVersion = lib.mkDefault "24.11";

      # Enable rnnoise suppression on the microphone. (OpenTabletDriver is a
      # gaming capability and lives in `nixosModules.gaming` instead.)
      hardware.scarlett2i2.rnnoise = {
        enable = true;
        device = "alsa_input.usb-Focusrite_Scarlett_2i2_4th_Gen_S2X3CBU512BB15-00.HiFi__Mic2__source";
      };

      boot.kernelPackages = pkgs.linuxPackages_latest;
    };

    # NOTE: The below seperation will stay, but i don't *really* like it. It's too much config with little gain.
    # We should find another solution to writing host-specific config, that needs to exist in the home-configuration

    # Host-specific half of the user session. `nixosModules.maj` layers the
    # shared `homeModules.maj` on top of this, and the standalone
    # `homeConfigurations.maj` in `modules/users/maj.nix` imports it directly.
    homeModules.desktop = {
      imports = [inputs.fancontrol-gui.homeManagerModules.default];

      # `pkgs.fancontrol-gui` was removed from nixpkgs (outdated KF5 deps); this
      # upstream module installs the package from the flake input.
      programs.fancontrol-gui.enable = true;

      # Monitor layout has to live here: home-manager is what writes
      # ~/.config/niri/config.kdl, and nixpkgs' `programs.niri` has no `settings`
      # option (that one comes from the niri flake's nixosModules, which is not
      # an input of this flake).
      wayland.windowManager.niri.settings.outputs = {
        "DP-3" = {
          mode = {
            width = 3440;
            height = 1440;
            refresh = 144.001;
          };
          scale = 1;
          position = {
            x = 0;
            y = 0;
          };
        };
        "DP-4" = {
          mode = {
            width = 2560;
            height = 720;
            refresh = 60.266;
          };
          scale = 1;
          position = {
            x = 440;
            y = 1440;
          };
        };
      };
    };

    # Maj's session on THIS host: standalone home-manager build, kept here because it
    # is host-specific (system, stateVersion, and homeModules.desktop above).
    # The user module in modules/users/maj.nix stays host-agnostic.
    homeConfigurations.maj = inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = import inputs.nixpkgs {system = "x86_64-linux";};
      modules =
        [self.homeModules.maj]
        ++ profileModules
        ++ [
          {
            home = {
              username = "maj";
              homeDirectory = "/home/maj";
              # Standalone home-manager build: no NixOS parent to inherit from.
              stateVersion = "24.11";
            };

            # This profile builds its own package set, so the licence/unfree
            # settings the NixOS path inherits from the system go here. They must
            # NOT live in homeModules.maj: home-manager.useGlobalPkgs forbids
            # nixpkgs options in modules shared with the NixOS profile.
            nixpkgs.config = {
              allowUnfree = true;
              joypixels.acceptLicense = true;
            };
          }
        ];
    };
  };
}
