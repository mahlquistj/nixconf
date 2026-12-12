{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.gaming = {pkgs, ...}: {
    programs = {
      steam = {
        enable = true;
        package = pkgs.steamWithMillennium;
      };

      gamemode.enable = true;
    };

    hardware.steam-hardware.enable = true;

    services.udev = {
      packages = with pkgs; [
        game-devices-udev-rules
      ];

      extraRules = ''
        # Disable Sony DualSense (PS5) Touchpad acting as a mouse over USB
        ACTION=="add|change", KERNEL=="event[0-9]*", ATTRS{name}=="Sony Interactive Entertainment DualSense Wireless Controller Touchpad", ENV{LIBINPUT_IGNORE_DEVICE}="1", ENV{ID_INPUT_TOUCHPAD}="", ENV{ID_INPUT_MOUSE}=""
      '';
    };
  };

  flake.homeModules.gaming = {pkgs, ...}: {
    programs.mangohud = {
      enable = true;
      enableSessionWide = true;
    };

    home.packages = with pkgs; [
      lutris
      heroic
      protonup-qt
    ];
  };
}
