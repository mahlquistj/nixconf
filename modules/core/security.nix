{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.security = {
    security = {
      sudo.enable = true;
      polkit.enable = true;
    };
  };
}
