{self, ...}: {
  flake.homeModules.theming = {
    imports = with self.homeModules; [
      fonts
      fontSizes
      appearance
      matugen
      skwd-wall
      login-greeter
      gtk
      qt
    ];
  };
}
