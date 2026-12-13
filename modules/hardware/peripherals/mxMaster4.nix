{
  flake.nixosModules.mxMaster4 = {pkgs, ...}: {
    environment.systemPackages = with pkgs; [
      solaar
    ];
    hardware.logitech.wireless.enable = true;
  };
}
