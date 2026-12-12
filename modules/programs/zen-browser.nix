{inputs, ...}: {
  flake.homeModules.zen-browser = {
    config,
    pkgs,
    lib,
    ...
  }: let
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
            (with pkgs.firefox-addons; [
              ublock-origin
              dashlane
              youtube-recommended-videos
            ])
            ++ lib.optionals
            (config.programs.vicinae.enable or false)
            vicinae-addon;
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
