{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.radeon9070xt = {pkgs, ...}: let
    inherit (pkgs.stdenv.hostPlatform) system;
    stablePkgs = inputs.nixpkgs-stable.legacyPackages.${system};
  in {
    environment.systemPackages = with stablePkgs; [
      lact
      clinfo
      rocmPackages.rocminfo
    ];

    hardware = {
      amdgpu = {
        opencl.enable = true;
        overdrive.enable = true;
      };

      graphics = with stablePkgs; {
        enable = true;
        package = mesa;
        package32 = pkgsi686Linux.mesa;
        enable32Bit = true;
        extraPackages = [
          rocmPackages.clr.icd
          vulkan-loader
          vulkan-validation-layers
          libvdpau-va-gl
          libva-vdpau-driver
        ];
      };
    };

    boot.initrd.kernelModules = ["amdgpu"];

    systemd = {
      tmpfiles.rules = [
        "L+    /opt/rocm/hip   -    -    -     -    ${stablePkgs.rocmPackages.clr}"
      ];
    };
  };
}
