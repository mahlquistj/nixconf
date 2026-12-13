{
  self,
  inputs,
  ...
}: {
  flake.homeModules.hytale = {pkgs, ...}: {
    home.packages = [
      inputs.hytale.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
  };
}
