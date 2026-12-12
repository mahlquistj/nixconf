{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.nix = {
    nix = {
      settings.experimental-features = ["nix-command" "flakes"];
      optimise.automatic = true;
      gc = {
        automatic = true;
        randomizedDelaySec = "14m";
        options = "--delete-older-than 10d";
      };
    };

    nixpkgs.config.allowUnfree = true;
  };
}
