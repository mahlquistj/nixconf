{
  flake.nixosModules.xbox360receiver = {
    boot = {
      kernelModules = ["uinput"];
      kernelPatches = [
        {
          # Make my unofficial receiver work for my GH guitar
          name = "xpad-unofficial-wireless-receiver-presence";
          patch = ../../../pkgs/patches/xpad-unofficial-receiver.patch;
        }
      ];
    };

    hardware.uinput.enable = true;
  };
}
