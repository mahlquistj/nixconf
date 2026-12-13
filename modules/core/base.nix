{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.base = {pkgs, ...}: {
    imports = with self.nixosModules; [
      nix
      networking
      security
      myHomeManager
      shells
    ];

    users.defaultUserShell = pkgs.bash;

    # Home Manager's `dconf.settings` writes through the dconf dbus service at
    # activation; without this the switch fails with a systemd/dbus error.
    # Also provides the dconf CLI and the GIO dconf module for unwrapped apps.
    programs.dconf.enable = true;

    # Was `services.openssh.enable` in config/shared/programs.nix. It is a NixOS
    # option, so it cannot live in a home module.
    services.openssh.enable = true;

    environment.systemPackages = with pkgs; [
      git
      nano
    ];
  };
}
