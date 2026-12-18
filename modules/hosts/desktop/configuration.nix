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

        # D-Bus plumbing (power-profiles-daemon) that quickshell widgets talk
        # to. The shell itself is per-user: `homeModules.quickshell`.
        quickshell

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

      time.timeZone = "Europe/Copenhagen";

      i18n.defaultLocale = "en_US.UTF-8";

      i18n.extraLocaleSettings = {
        LC_ADDRESS = "en_US.UTF-8";
        LC_IDENTIFICATION = "en_US.UTF-8";
        LC_MEASUREMENT = "en_US.UTF-8";
        LC_MONETARY = "en_US.UTF-8";
        LC_NAME = "en_US.UTF-8";
        LC_NUMERIC = "en_US.UTF-8";
        LC_PAPER = "en_US.UTF-8";
        LC_TELEPHONE = "en_US.UTF-8";
        LC_TIME = "en_US.UTF-8";
      };

      console.keyMap = "us";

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

      networking.hostName = "desktop";
      location.provider = "geoclue2";

      # Pinned to when this host was first installed; the home-manager profile
      # inherits it through nixosModules.maj, so changing it here shifts the
      # option defaults applied to the user session too.
      system.stateVersion = lib.mkDefault "24.11";

      # Enable rnnoise suppression on the microphone. (OpenTabletDriver is a
      # gaming capability and lives in `nixosModules.gaming` instead.)
      #
      # This may not be needed anymore due to Krisp being available in Discord Phoenix
      #
      # hardware.scarlett2i2.rnnoise = {
      #   enable = true;
      #   device = "alsa_input.usb-Focusrite_Scarlett_2i2_4th_Gen_S2X3CBU512BB15-00.HiFi__Mic2__source";
      # };

      # Give the GPU-ID to lact to enable gamemode specific profiles for my GPU
      hardware.radeon9070xt.lact.gpuId = "1002:7550-1043:0613-0000:03:00.0";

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

      # This host's RX 9070 XT makes Phoenix's screenshare stutter for viewers while
      # the local desktop stays responsive: RADV encodes AV1 through Vulkan Video and
      # blocks on queue fences behind the game's in-flight submissions. Hiding the
      # extensions moves the same AV1 encode to Mesa's VA-API/VCN path. Measured
      # 2026-12-14 on an identical launch command: `vk-video-wait` disappears, the VA
      # driver (libgallium) stays mapped, encode threads stay at ~60%/27% CPU (so not
      # software AV1), stream TX goes ~2.2 -> ~5.6 Mbps, and viewers report no lag.
      # The residual spikes when switching niri workspaces are a separate, compositor
      # side effect (re-layout/blur burst jumping the encoder's fence chain).
      my.discord-phoenix.disableRadvVulkanVideo = false;

      # Monitor layout has to live here: home-manager is what writes
      # ~/.config/niri/config.kdl, and nixpkgs' `programs.niri` has no `settings`
      # option (that one comes from the niri flake's nixosModules, which is not
      # an input of this flake).
      #
      # niri wants repeated `output "NAME" { .. }` nodes, so this goes through
      # home-manager's _children/_args/_props escape hatches: _args gives the
      # monitor name, _props gives position x=/y=.
      wayland.windowManager.niri.settings._children = [
        {
          output = {
            _args = ["DP-3"];
            scale = 1;
            position._props = {
              x = 0;
              y = 0;
            };
            # niri's `mode` takes a single "WIDTHxHEIGHT@REFRESH" argument
            mode = "3440x1440@144.001";
          };
        }
        {
          output = {
            _args = ["DP-4"];
            scale = 1;
            position._props = {
              x = 440;
              y = 1440;
            };
            mode = "2560x720@60.266";
          };
        }
      ];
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
