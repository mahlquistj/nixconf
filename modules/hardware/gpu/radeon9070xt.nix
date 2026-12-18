{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.radeon9070xt = {
    config,
    lib,
    pkgs,
    ...
  }: let
    inherit (pkgs.stdenv.hostPlatform) system;
    stablePkgs = inputs.nixpkgs-stable.legacyPackages.${system};

    cfg = config.hardware.radeon9070xt.lact;

    # Shared GPU settings across all profiles
    mkGpuSettings = {
      performanceLevel ? "auto",
      powerLimit ? null,
      voltageOffset ? 0,
    }:
      {
        performance_level = performanceLevel;
        voltage_offset = voltageOffset;

        pmfw_options = {
          zero_rpm = false;
        };
      }
      // lib.optionalAttrs (powerLimit != null) {
        power_cap = powerLimit;
      };

    # Desktop power-saving profile
    desktop = mkGpuSettings {
      performanceLevel = "low";
      powerLimit = 290.0;
      voltageOffset = -40;
    };

    # Primary gaming profile
    gamingBalanced = mkGpuSettings {
      powerLimit = 275.0;
      voltageOffset = -60;
    };

    # Reduced power consumption and coil whine
    gamingQuiet = mkGpuSettings {
      powerLimit = 250.0;
      voltageOffset = -75;
    };

    # Factory performance settings
    stockPerformance = mkGpuSettings {};
  in {
    options.hardware.radeon9070xt.lact = {
      gpuId = lib.mkOption {
        type = lib.types.str;
        description = ''
          LACT GPU identifier for the Radeon RX 9070 XT,
          obtained using `lact cli list-gpus`.
        '';
      };
    };

    config = {
      environment.systemPackages = with pkgs; [
        lact
        clinfo
        rocmPackages.rocminfo
      ];

      # LACT daemon
      services.lact = {
        enable = true;

        settings = {
          version = 7;

          daemon = {
            log_level = "info";
            admin_group = "wheel";
            disable_clocks_cleanup = false;
          };

          apply_settings_timer = 5;
          auto_switch_profiles = true;
          current_profile = null;

          # Built-in Default profile
          gpus = {
            "${cfg.gpuId}" = desktop;
          };

          profiles = {
            "Gaming Balanced" = {
              gpus = {
                "${cfg.gpuId}" = gamingBalanced;
              };

              rule = {
                type = "gamemode";
              };
            };

            "Gaming Quiet" = {
              gpus = {
                "${cfg.gpuId}" = gamingQuiet;
              };
            };

            "Stock Performance" = {
              gpus = {
                "${cfg.gpuId}" = stockPerformance;
              };
            };
          };
        };
      };

      # Allow LACT to persist runtime profile changes.
      environment.etc."lact/config.yaml".mode = "0600";

      hardware = {
        amdgpu = {
          opencl.enable = true;
          overdrive.enable = true;
        };

        # Keep Mesa on stable and ROCm on the system package set
        graphics = {
          enable = true;
          package = stablePkgs.mesa;
          package32 = stablePkgs.pkgsi686Linux.mesa;
          enable32Bit = true; # For 32 bit applications
          extraPackages = with pkgs; [
            rocmPackages.clr.icd
            vulkan-loader
            vulkan-validation-layers
            libvdpau-va-gl
            libva-vdpau-driver
          ];
        };
      };

      boot.initrd.kernelModules = ["amdgpu"];

      # Handle programs that hardcode the old FHS path to ROCm
      systemd = {
        # Runtime dependencies for LACT's GameMode detection
        services.lactd.path = with pkgs; [
          sudo
          systemd
        ];
        tmpfiles.rules = [
          "L+    /opt/rocm/hip   -    -    -     -    ${pkgs.rocmPackages.clr}"
        ];
      };
    };
  };
}
