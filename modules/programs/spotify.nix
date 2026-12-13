{inputs, ...}: {
  flake.homeModules.spotify = {
    config,
    lib,
    pkgs,
    ...
  }: let
    spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  in {
    imports = [inputs.spicetify-nix.homeManagerModules.spicetify];

    theme.matugen.templates.spicetify = {
      upstream = "spicetify.ini";
      output_path = "${config.xdg.configHome}/spicetify/Themes/Sleek/color.ini";
      post_hook = "spicetify apply -n";
    };

    programs.spicetify = {
      enable = true;
      spotifyPackage = pkgs.spotify;

      theme = spicePkgs.themes.text;

      enabledExtensions = with spicePkgs.extensions; [
        fullAppDisplay
        shuffle
      ];

      enabledCustomApps = with spicePkgs.apps; [newReleases];
    };
  };
}
