{
  flake.homeModules.obsidian = {
    config,
    lib,
    pkgs,
    ...
  }: {
    programs.obsidian = {
      enable = true;

      vaults = {
        notes = {};
      };

      defaultSettings = {
        # Pinned from GitHub release assets; add a file per plugin in
        # pkgs/obsidian-plugins/*.nix (team-relay.nix is deprecated, deliberately
        # not listed). These live outside modules/ because import-tree treats every
        # .nix file under modules/ as a flake-parts module.
        communityPlugins = map (p: pkgs.callPackage p { }) [
          ../../pkgs/obsidian-plugins/excalidraw.nix
          ../../pkgs/obsidian-plugins/kanban.nix
          ../../pkgs/obsidian-plugins/relay.nix
        ];

        app = {
          vimMode = true;
        };

        appearance = {
          # MATUGEN MISSING - cssTheme needs a Matugen-generated Obsidian theme
          # (see home/shared/themes/, which is still Catppuccin based).
          cssTheme = "Catppuccin";
          theme = "obsidian";
          # MATUGEN MISSING - was the Catppuccin Mocha "peach" accent colour.
          accentColor = "#fab387";

          interfaceFontFamily = lib.mkDefault config.theme.fonts.monospace.name;
          textFontFamily = lib.mkDefault config.theme.fonts.monospace.name;
          monospaceFontFamily = lib.mkDefault config.theme.fonts.monospace.name;
        };

        corePlugins = [
          "file-explorer"
          "global-search"
          "switcher"
          "graph"
          "backlink"
          "canvas"
          "outgoing-link"
          "tag-pane"
          "page-preview"
          "daily-notes"
          "templates"
          "note-composer"
          "command-palette"
          "editor-status"
          "bookmarks"
          "outline"
          "word-count"
          "sync"
        ];
      };
    };
  };
}
