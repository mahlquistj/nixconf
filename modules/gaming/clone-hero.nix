{
  self,
  inputs,
  ...
}: {
  flake.homeModules.clone-hero = {pkgs, ...}: {
    home.packages = with pkgs; [
      clonehero
    ];
  };
}
