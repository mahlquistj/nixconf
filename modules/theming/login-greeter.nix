# Keeps the login greeter's palette in step with the wallpaper.
#
# This is the home-manager half of `nixosModules.login` (the greeter itself is a
# system service). It registers a Matugen template and a post-hook that hands the
# result to the greeter's own privileged helper, so `pkexec` + a polkit rule — not
# a group membership or a writable `/var/lib` — is what lets the sync cross into
# root-owned state.
#
# The contract is taken from the greeter source rather than guessed:
#
# * staging directory must be exactly `$XDG_RUNTIME_DIR/noctalia-greeter-sync`
#   (`kStagingDirectoryName` + `openPrivateRuntimeStaging`, which rejects any other
#   path and requires `/run/user/<uid>` to be caller-owned and not group/world
#   writable — true of a systemd runtime dir);
# * it may contain `sync.toml` (<= 256 KiB), wallpapers named `wallpaper.<ext>` or
#   `wallpaper-<connector>.<ext>` (<= 256 MiB), and `output_layout`/
#   `output_transforms`/`output_scales`;
# * the staged `sync.toml` must carry `appearance.scheme = "Synced"`, a
#   `theme_mode` of `light`/`dark`, a *complete* `[appearance.palette]`, and every
#   `[appearance.wallpaper].path` must be `/var/lib/noctalia-greeter/<staged name>`
#   — i.e. reference a file staged next to it, not the original image path.
{inputs, ...}: {
  flake.homeModules.login-greeter = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.theme.login-greeter;

    # `kDefaultSyncedDataDir`; the helper rewrites staged wallpaper paths here.
    stateDir = "/var/lib/noctalia-greeter";

    # Same package instance as the system's, because home-manager shares the
    # package set (`useGlobalPkgs`), so this path is the one nixpkgs' polkit rule
    # whitelists — it compares `action.lookup("program")` against exactly
    # `getExe' cfg.package "noctalia-greeter-apply-appearance"`.
    helper = lib.getExe' pkgs.noctalia-greeter "noctalia-greeter-apply-appearance";

    palettePath = "${config.xdg.stateHome}/noctalia-greeter/palette.toml";

    syncScript = pkgs.writeShellScriptBin "login-greeter-sync" ''
      set -euo pipefail

      # Matugen runs post-hooks with no arguments, so the wallpaper and the
      # resolved mode are passed down by `apply-colors` through the environment.
      image="''${APPLY_COLORS_IMAGE:-}"
      mode="''${APPLY_COLORS_MODE:-${cfg.themeMode}}"
      helper="${helper}"

      case "$mode" in
        light | dark) ;;
        *) mode="${cfg.themeMode}" ;;
      esac

      staging="''${XDG_RUNTIME_DIR:-}/noctalia-greeter-sync"
      if [ -z "''${XDG_RUNTIME_DIR:-}" ] || [ ! -f "${palettePath}" ]; then
        echo "login-greeter-sync: no runtime dir or palette, skipping" >&2
        exit 0
      fi

      rm -rf "$staging"
      mkdir -p -m 0700 "$staging"

      {
        printf '[appearance]\nscheme = "Synced"\ntheme_mode = "%s"\n' "$mode"
        # A wallpaper only rides along if we can actually stage the file; the
        # helper rejects a path with no matching staged image, hence the guards.
        ${lib.optionalString cfg.syncWallpaper ''
          if [ -n "$image" ] && [ -r "$image" ]; then
            ext="''${image##*.}"
            case "''${ext,,}" in
              png | jpg | jpeg | webp | jxl)
                ext="''${ext,,}"
                cp -- "$image" "$staging/wallpaper.$ext"
                printf '\n[appearance.wallpaper]\npath = "%s/wallpaper.%s"\nfill_mode = "%s"\n' \
                  "${stateDir}" "$ext" "${cfg.fillMode}"
                ;;
              *)
                echo "login-greeter-sync: '$image' is not a still image, colours only" >&2
                ;;
            esac
          fi
        ''}
        cat "${palettePath}"
      } > "$staging/sync.toml"

      # Greeter 1.3.1 and older have no constrained sync action at all.
      if ! "$helper" --supports secure-sync-v1 >/dev/null 2>&1; then
        echo "login-greeter-sync: installed greeter lacks secure-sync-v1, skipping" >&2
        rm -rf "$staging"
        exit 0
      fi

      # `--disable-internal-agent` and the timeout keep this from hanging the
      # wallpaper daemon: this runs from a systemd user service with neither a tty
      # nor a polkit agent, so a prompt would simply block until the helper dies.
      if ! timeout 30s pkexec --disable-internal-agent "$helper" --sync "$staging"; then
        echo "login-greeter-sync: the greeter refused the sync (check my.login.passwordlessSyncUsers)" >&2
      fi

      rm -rf "$staging"
    '';
  in {
    options.theme.login-greeter = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = config.theme.matugen.enable;
        defaultText = lib.literalExpression "config.theme.matugen.enable";
        description = ''
          Sync Matugen colours to the login greeter. Useless unless the system
          also enables `my.login`, but that cannot be asserted from here: a
          home module must not read `osConfig` (the standalone profile has no
          `osConfig` at all).
        '';
      };

      themeMode = lib.mkOption {
        type = with lib.types; enum ["dark" "light"];
        default = "dark";
        description = ''
          Mode used when a wallpaper change arrives without one. Kept separate from
          `theme.colorScheme` because that may be `auto`, which is exactly what the
          daemon resolves at runtime — and it is a system-side choice here, since
          the greeter cannot read the home-module value it was derived from.
        '';
      };

      syncWallpaper = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Stage the current wallpaper alongside the palette so the login screen
          shows the same image. Set to `false` to follow only the colours and keep
          the built `my.login.wallpaper` background.
        '';
      };

      fillMode = lib.mkOption {
        type = with lib.types; enum ["center" "crop" "fit" "stretch" "repeat" "span"];
        default = "crop";
        description = ''
          Fill mode for the *synced* wallpaper. `my.login.fillMode` only governs the
          static fallback, because the staged file is written by this script.
        '';
      };
    };

    config = lib.mkIf cfg.enable {
      home.packages = [syncScript];

      theme.matugen.templates.login-greeter = {
        source = ../templates/noctalia-greeter.toml;
        output_path = palettePath;
        # Bare executable path, deliberately: matugen runs this through
        # `$SHELL -c`, so any shell operator here is interpreted by whatever the
        # user's login shell happens to be (`|| true` parses as an error under
        # nushell). Not needed anyway — the script exits 0 on every skip path, and
        # matugen ignores hook failures regardless (rc stayed 0 when the hook was
        # missing/unparseable), so a greeter that refuses the sync cannot break
        # palette generation for the other apps.
        post_hook = lib.getExe syncScript;
      };
    };
  };
}
