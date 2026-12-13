{inputs, ...}: {
  flake.homeModules.discord = {
    config,
    lib,
    ...
  }: {
    imports = [inputs.nixcord.homeModules.nixcord];

    programs.nixcord = {
      enable = true;

      # Legacy Discord is off in favour of the Phoenix client
      discord = {
        enable = false;
        phoenix.enable = true;
      };
    };
  };
}
