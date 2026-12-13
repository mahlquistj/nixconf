{
  flake.homeModules.swaync = {
    pkgs,
    config,
    lib,
    ...
  }: {
    home.packages = with pkgs; [
      gnome.gvfs # fix for swaync mpris widget
    ];

    services.swaync = {
      enable = true;
      settings = {
        text-empty = "";
        widgets = [
          "title"
          "dnd"
          "volume"
          "inhibitors"
          "notifications"
          "mpris"
        ];
        widget-config = {
          mpris = {
            blur = true;
          };
          volume = {
            label = "";
          };
        };
      };
    };
  };
}
