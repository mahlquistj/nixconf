{
  self,
  inputs,
  ...
}: {
  flake.homeModules.minecraft = {pkgs, ...}: {
    home.packages = with pkgs; [
      prismlauncher
    ];
  };
}
