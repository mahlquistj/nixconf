{
  flake.homeModules.zoxide = {
    config,
    lib,
    pkgs,
    ...
  }: {
    programs.zoxide = {
      enable = true;

      # `zoxide init bash` is emitted at order 2000, i.e. after the ble.sh
      # autoloads but before `ble-attach` (order 3000), so its completion
      # definitions are taken over by the ble.sh completion engine.
      enableBashIntegration = true;
    };
  };
}
