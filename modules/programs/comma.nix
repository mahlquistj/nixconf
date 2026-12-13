{ inputs, ... }:
{
  flake.homeModules.comma = {
    # comma itself comes from nixpkgs; nix-index-database provides the
    # `programs.nix-index-database.comma` option and the comma-with-db wrapper
    # that resolves packages through the nix-index cache.
    # Ported from home/shared/default.nix:43.
    imports = [ inputs.nix-index-database.homeModules.nix-index ];

    programs.nix-index-database.comma.enable = true;
  };
}
