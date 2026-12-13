{
  self,
  inputs,
  ...
}: {
  # TODO: Make a sort of gaming "capabilities" option for different hosts
  # This would enable us to e.g. only install star-citizen, steam, etc. on
  # hosts that can either handle them or are designated as "gaming" machines.
  # We, as an example, also don't want to install games on a work based pc.
  #
  # Maybe gaming.packages = [] would be fitting?

  flake.nixosModules.gaming = {pkgs, ...}: {
    programs = {
      steam = {
        enable = true;
        package = pkgs.steamWithMillennium;
      };

      gamemode.enable = true;
    };

    # Session-side game list is `homeModules.games`. Kept here rather than in the
    # host file so a non-gaming host cannot forget it, and because it was briefly
    # written as `hardware.hardware.opentabletdriver` inside the host's
    # `hardware = {}` block, which is not an option and broke the toplevel eval.
    hardware.opentabletdriver.enable = true;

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
      gamescope
      wine
      winetricks
    ];
  };
}
