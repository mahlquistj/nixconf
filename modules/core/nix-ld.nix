{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.nix-ld = {pkgs, ...}: {
    programs = {
      nix-ld = {
        enable = true;
        libraries = with pkgs; [
          icu
          libglvnd
          libx11
          libxcursor
          libxi
          libxrandr
          wayland
          libxkbcommon
          vulkan-loader
          alsa-lib
          stdenv.cc.cc.lib
        ];
      };
    };
  };
}
