{
  self,
  inputs,
  ...
}: {
  flake = {
    nixosModules.star-citizen-kernel-options = _: {
      # Compatability options
      boot.kernel.sysctl = {
        "vm.max_map_count" = 16777216;
        "fs.file-max" = 524288;
      };
    };

    homeModules.star-citizen = {pkgs, ...}: {
      home.packages = [
        inputs.nix-citizen.packages.${pkgs.stdenv.hostPlatform.system}.rsi-launcher
      ];
    };
  };
}
