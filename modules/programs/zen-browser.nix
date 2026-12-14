{inputs, ...}: {
  flake.homeModules.zen-browser = {
    config,
    pkgs,
    lib,
    ...
  }: let
    # The addons below are not all free (`dashlane`, and
    # `youtube-recommended-videos`' unhook EULA), and rycee's set is generated
    # against its own nixpkgs instance with an empty config — so
    # `inputs.firefox-addons.packages` refuses to evaluate them. Overlaying
    # `firefox-addons` onto the shared package set is not available here anyway
    # (`home-manager.useGlobalPkgs = true` forbids `nixpkgs.*` in home modules),
    # so build a throwaway set with the licence switched on. Verified: this yields
    # the exact same `stdenv` and addon derivations as the global set, so nothing
    # is rebuilt — the only cost is lazily evaluating a few attributes.
    addonPkgs = import inputs.nixpkgs {
      system = pkgs.stdenv.hostPlatform.system;
      config = {allowUnfree = true;};
      overlays = [inputs.firefox-addons.overlays.default];
    };

    # Builder mirroring rycee's `buildFirefoxXpiAddon` from
    # https://gitlab.com/rycee/nur-expressions/-/tree/master/pkgs/firefox-addons,
    # for addons that set doesn't carry yet. Home-manager requires `addonId` in
    # passthru (see hm modules/programs/firefox/mkFirefoxModule.nix).
    buildFirefoxXpiAddon = {
      pname,
      version,
      addonId,
      url,
      sha256,
      meta ? {},
    }:
      pkgs.stdenv.mkDerivation {
        name = "${pname}-${version}";
        inherit meta;

        src = pkgs.fetchurl {inherit url sha256;};

        preferLocalBuild = true;
        allowSubstitutes = true;

        passthru = {inherit addonId;};

        buildCommand = ''
          dst="$out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"
          mkdir -p "$dst"
          install -v -m644 "$src" "$dst/${addonId}.xpi"
        '';
      };

    # Not in the firefox-addons set (as of the pinned rev). New releases:
    #   curl -s https://addons.mozilla.org/api/v5/addons/addon/vicinae/versions/ | jq '.results[0]'
    #   nix-prefetch-url <file.url>
    vicinae-addon = buildFirefoxXpiAddon {
      pname = "vicinae";
      version = "1.2.0";
      addonId = "firefox@vicinae.com";
      url = "https://addons.mozilla.org/firefox/downloads/file/5224510/vicinae-1.2.0.xpi";
      sha256 = "sha256-oO95Ci0edJUQq5U+ZbNKjo4EJEzE+E5H0AKIgocrIoA=";
      meta = with lib; {
        homepage = "https://addons.mozilla.org/en-US/firefox/addon/vicinae/";
        description = "Vicinae browser integration (native messaging bridge to the launcher)";
        license = licenses.mit;
        platforms = platforms.all;
      };
    };
  in {
    imports = [
      inputs.zen-browser.homeModules.beta
    ];

    programs.zen-browser = {
      enable = true;
      setAsDefaultBrowser = true;

      profiles.default = {
        extensions = {
          packages =
            [
              addonPkgs.firefox-addons.ublock-origin
              addonPkgs.firefox-addons.dashlane
              addonPkgs.firefox-addons.youtube-recommended-videos
            ]
            ++ lib.optionals (config.programs.vicinae.enable or false) [
              vicinae-addon
            ];
        };

        settings = {
          "zen.widget.linux.transparency" = true;
          "browser.tabs.allow_transparent_browser" = true;
          "widget.transparent-windows" = true;
        };
      };
    };
  };
}
