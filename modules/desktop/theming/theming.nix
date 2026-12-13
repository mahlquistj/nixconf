{self, ...}: {
  flake.homeModules.theming = {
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
