{
  self,
  inputs,
  ...
}: {
  flake.homeModules.osu-lazer = {pkgs, ...}: {
    home.packages = with pkgs; [
      osu-lazer-bin
    ];
  };
}
