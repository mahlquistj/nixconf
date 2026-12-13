{
  self,
  inputs,
  ...
}: {
  flake = {
    nixosConfigurations.desktop = inputs.nixpkgs.lib.nixosSystem {
      modules = [
        self.nixosModules.desktop
        self.nixosModules.myHomeManager
      ];
    };

    nixosModules.desktop = {pkgs, ...}: {
      imports = with self.nixosModules; [
        ./hardware-configuration.nix
        base
        nix-ld
        systemd-boot

        # Hardware
        radeon9070xt # GPU
        audio
        scarlett2i2 # Audio interface
        bluetooth

        # Window manager
        niri
        wl-clipboard

        # Gaming stuff
        star-citizen-kernel-options
        gaming

        # User(s)
        maj
      ];

      environment.systemPackages = with pkgs; [
        ffmpeg
      ];

      networking.hostName = "maj-desktop";

      hardware = {
        opentabletdriver.enable = true;
        uinput.enable = true;

        # Enable rnnoise suppression on the microphone
        scarlett2i2.rnnoise = {
          enable = true;
          device = "alsa_input.usb-Focusrite_Scarlett_2i2_4th_Gen_S2X3CBU512BB15-00.HiFi__Mic2__source";
        };
      };

      boot.kernelPackages = pkgs.linuxPackages_latest;
    };
  };
}
