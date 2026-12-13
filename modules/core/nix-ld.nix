{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.nix-ld = {pkgs, ...}: {
    programs = {
      nix-ld = {
        enable = true;
        # Assigning `libraries` is a total redefinition, not an addition — the
        # nixpkgs default is `[ ]` (nixos/modules/programs/nix-ld.nix:30). The
        # second half below is the X/GTK/font stack the pre-flake
        # `config/shared/programs.nix` used to list; without it prebuilt binaries
        # (Steam games, wine prefixes, AppImages, plugin bundles) die with
        # `error while loading shared libraries: libxcb.so.1`.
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

          glib
          cairo
          pango
          harfbuzz
          fontconfig
          freetype
          libxcb
          xcbutil
          xcbutilkeysyms
          # `xorg.libICE`/`libSM`/`libXext` left the xorg package set in this
          # nixpkgs (deprecation warnings); the flat names are the same packages.
          libice
          libsm
          libxext
          expat
          curl
          zstd
        ];
      };
    };
  };
}
