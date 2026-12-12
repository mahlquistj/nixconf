{
  self,
  inputs,
  ...
}: {
  flake.homeModules.theming = {
    pkgs,
    config,
    lib,
    ...
  }: {
    imports = with self.homeModules; [
      fonts
      fontSizes
      appearance
      matugen
      skwd-wall
      gtk
      qt
    ];
  };
}
