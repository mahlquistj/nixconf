{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.radeon9070xt = {pkgs, ...}: let
    inherit (pkgs.stdenv.hostPlatform) system;
    stablePkgs = inputs.nixpkgs-stable.legacyPackages.${system};
  in {
    environment.systemPackages = with pkgs; [
      lact
      clinfo
      rocmPackages.rocminfo
    ];

    # LACT daemon
    services.lact.enable = true;

    hardware = {
      amdgpu = {
        opencl.enable = true;
        overdrive.enable = true;
      };

      # Only mesa comes from stable. The ROCm ICD must come from the system
      # package set: `hardware.amdgpu.opencl` already adds
      # `rocmPackages.clr.icd` from `pkgs`, and a second (stable) build of the
      # same ICD collides in the graphics-drivers env with
      #   "two given paths contain a conflicting subpath:
      #    .../etc/OpenCL/vendors/amdocl64.icd"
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
      tmpfiles.rules = [
        "L+    /opt/rocm/hip   -    -    -     -    ${pkgs.rocmPackages.clr}"
      ];
    };
  };
}
