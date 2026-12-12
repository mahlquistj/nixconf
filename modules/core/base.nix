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
    ];

    users.defaultUserShell = pkgs.bash;

    environment.systemPackages = with pkgs; [
      git
      nano
    ];
  };
}
