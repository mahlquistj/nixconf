{
  flake.homeModules.yazi = {
    config,
    ...
  }: {
    programs.yazi = {
      enable = true;
      shellWrapperName = "y";

      settings = {
        mgr.show_hidden = true;
      };

      # `programs.yazi.theme` is deliberately left unset: home-manager would
      # render it as a read-only store symlink at ~/.config/yazi/theme.toml
      # (modules/programs/yazi.nix: `yazi/theme.toml = mkIf (cfg.theme != {})`),
      # and matugen cannot write its palette through a store symlink. Leaving it
      # empty means the generated file below is the single writer.
      theme = {};
    };

    # The upstream template is a plain yazi theme.toml with {{colors.*}} roles,
    # so it drops straight into the path yazi reads. Yazi watches its config
    # directory and reloads themes without a restart.
    theme.matugen.templates.yazi = {
      upstream = "yazi-theme.toml";
      output_path = "${config.xdg.configHome}/yazi/theme.toml";
    };
  };
}
