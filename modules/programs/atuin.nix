{
  flake.homeModules.atuin = {
    config,
    lib,
    pkgs,
    ...
  }: {
    programs.atuin = {
      enable = true;

      # Sources bash-preexec and `atuin init bash` (order 1000), i.e. after
      # ble.sh is loaded but before it is attached, so Atuin registers its
      # `ble/complete/auto-complete/source:atuin-history` autosuggest source.
      enableBashIntegration = true;

      # Keep Ctrl-R for Atuin; the up arrow stays with ble.sh's history menu.
      flags = [ "--disable-up-arrow" ];

      settings = {
        auto_sync = false;
        update_check = false;

        search_mode = "fuzzy";

        # Every shell sees the whole history, which is the point of running
        # Atuin instead of the plain bash history.
        filter_mode = "global";

        style = "compact";
        inline_height = 20;
        enter_accept = false;
      };
    };
  };
}
