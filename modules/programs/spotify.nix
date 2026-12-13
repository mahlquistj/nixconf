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
      # Matugen runs hooks through `$SHELL -c`, and spicetify-nix wires its CLI
      # into the activation rather than onto PATH, so name the binary explicitly.
      post_hook = "${lib.getExe config.programs.spicetify.spicetifyPackage} apply -n";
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
