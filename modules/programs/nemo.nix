{
  flake.homeModules.nemo = {pkgs, ...}: {
    home.packages = with pkgs; [
      nemo-with-extensions
    ];
  };
}
