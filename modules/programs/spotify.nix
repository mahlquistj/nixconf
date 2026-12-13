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
      # Deliberately no post_hook. spicetify-nix patches Spotify at *build* time,
      # so the tree it points at is a read-only store path; a runtime
      # `spicetify apply` can neither back it up nor write to it, and reported
      # "You haven't backed up and Spotify cannot be backed up at this state" on
      # every wallpaper change while also hitting the GitHub release API until it
      # rate-limited. color.ini is still regenerated; getting it into the client
      # means making spicetify-nix consume it at build time, still undecided.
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
