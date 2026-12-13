{
  flake.homeModules.swaync = {
    config,
    lib,
    ...
  }: {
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
