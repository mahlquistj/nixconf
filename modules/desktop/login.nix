# Login greeter: greetd + noctalia-greeter.
#
# Replaces the SDDM module (`config/shared/display_manager.nix`). Why this stack:
#
# * It is a **display greeter only** — it is *not* the Noctalia shell and does not
#   pull it in. The shell is an optional extra that provides a "Sync Now" button;
#   without it, Nix owns the config outright, which is what we want anyway.
# * It embeds its own wlroots compositor (`wlroots_0_20` in
#   `pkgs/by-name/no/noctalia-greeter/package.nix`), so — unlike airlock — there is
#   no `cage` layer, no Xorg, and `services.xserver.enable` can go away entirely.
# * Its config splits cleanly along declarative lines: `greeter.toml` is the
#   administrator file and is *never* rewritten by the greeter UI or by sync
#   (`docs/user/configuration.md:8`); mutable state lives in `sync.toml`. nixpkgs
#   installs our generated `greeter.toml` there via a tmpfiles symlink.
# * The palette is addressed by Material 3 role names (`primary`, `on_surface`,
#   `surface_variant`, `outline`, `shadow`, …), which is Matugen's own vocabulary —
#   see `src/greeter/appearance_sync.h:47` for the authoritative key list. Colours
#   are wired from the home side by `homeModules.login-greeter` (§ theming).
{self, ...}: {
  flake.nixosModules.login = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.my.login;

    normalUsers = lib.attrNames (
      lib.filterAttrs (_: user: user.isNormalUser) config.users.users
    );

    # Keys the greeter reads out of `sync.toml` are merged under the administrator
    # file, so the palette deliberately does NOT appear here: a complete
    # `[appearance.palette]` in greeter.toml would override the live Matugen
    # palette forever (docs/user/configuration.md:35).
    settings =
      {
        session.default = cfg.session;
        appearance =
          {
            # "Synced" = take the palette from sync.toml (written by Matugen).
            scheme = "Synced";
            # The greeter parses snake_case keys (`examples/greeter.toml`); the
            # module passes `settings` straight to `pkgs.formats.toml`, so the
            # option names below must not leak into the file.
            theme_mode = cfg.themeMode;
            corner_radius_scale = cfg.cornerRadiusScale;
            font_family = cfg.font;
          }
          // lib.optionalAttrs (cfg.wallpaper != null) {
            wallpaper = {
              path = toString cfg.wallpaper;
              fill_mode = cfg.fillMode;
            };
          };
        keyboard = {
          inherit (cfg) layout;
        }
        // lib.optionalAttrs (cfg.variant != "") {
          inherit (cfg) variant;
        }
        // lib.optionalAttrs (cfg.options != "") {
          inherit (cfg) options;
        };
        clock = {
          enabled = true;
          position = "above-panel";
        };
        # nixpkgs' module fills in cursor.theme and cursor.path from `cursorTheme`
        # but never the size, so that one key comes from us.
        cursor.size = cfg.cursor.size;
        output =
          lib.optionalAttrs (cfg.output.name != null) {
            name = cfg.output.name;
          }
          // lib.optionalAttrs (cfg.output.layout != null) {
            layout = cfg.output.layout;
          }
          // lib.optionalAttrs (cfg.output.scales != null) {
            scales = cfg.output.scales;
          }
          // lib.optionalAttrs (cfg.output.scale != null) {
            scale = cfg.output.scale;
          };
      }
      // lib.optionalAttrs (cfg.user != null) {
        user.default = cfg.user;
      };
  in {
    options.my.login = {
      enable = lib.mkEnableOption "the Noctalia greetd greeter";

      session = lib.mkOption {
        type = lib.types.str;
        default = "niri";
        description = ''
          Wayland session selected at startup, matched against the `Name=` of the
          `.desktop` entries greetd can see. nixpkgs' niri module registers itself
          through `services.displayManager.sessionPackages`, so `niri` is listed
          without extra wiring.
        '';
      };

      user = lib.mkOption {
        type = with lib.types; nullOr str;
        default = if normalUsers == [ ] then null else builtins.head normalUsers;
        defaultText = lib.literalExpression "the first normal user, if any";
        description = ''
          Account preselected at startup, which also opens the password prompt
          immediately. `null` leaves the user picker as the first screen.
        '';
      };

      wallpaper = lib.mkOption {
        type = with lib.types; nullOr path;
        default = "${self}/media/wallpaper/3440x1440-login.png";
        example = lib.literalExpression "null";
        description = ''
          Wallpaper shown before the first Matugen sync of the session lands (the
          runtime sync installs the live wallpaper into
          `/var/lib/noctalia-greeter/` and takes over). Must be readable by the
          `greeter` user — a store path is, a private home is not.

          `media/wallpaper` ships a darkened `-login` variant per resolution so the
          panel text stays legible.
        '';
      };

      fillMode = lib.mkOption {
        type = with lib.types; enum ["center" "crop" "fit" "stretch" "repeat" "span"];
        default = "crop";
        description = ''
          `span` projects one image across the whole logical multi-monitor layout;
          with a single pinned output it behaves like `crop`.
        '';
      };

      themeMode = lib.mkOption {
        type = with lib.types; enum ["dark" "light"];
        default = "dark";
        description = ''
          Light/dark variant the palette is rendered in. Only a fallback: once
          Matugen has synced, `sync.toml` carries the mode that was resolved from
          the wallpaper change.
        '';
      };

      cornerRadiusScale = lib.mkOption {
        type = lib.types.float;
        default = 1.0;
        description = " scales every panel radius.";
      };

      font = lib.mkOption {
        type = lib.types.str;
        default = "Inter";
        description = ''
          Fontconfig family for the greeter UI. It must be installed *system-wide*
          (`fonts.packages` below) because the greeter runs as the `greeter` user
          and cannot see `home.packages` — the same reason `theme.fonts` is not
          reused here; that lives in the home-manager namespace.
        '';
      };

      fontPackage = lib.mkOption {
        type = lib.types.package;
        default = pkgs.inter;
        defaultText = lib.literalExpression "pkgs.inter";
        description = "Package providing `my.login.font`.";
      };

      cursor = lib.mkOption {
        type = with lib.types;
          submodule {
            options = {
              theme = lib.mkOption {
                type = lib.types.str;
                default = "phinger-cursors-light";
                description = "Cursor theme directory name (case-sensitive).";
              };

              size = lib.mkOption {
                type = lib.types.ints.unsigned;
                default = 24;
                description = "Cursor size in pixels.";
              };

              package = lib.mkOption {
                type = lib.types.package;
                default = pkgs.phinger-cursors;
                defaultText = lib.literalExpression "pkgs.phinger-cursors";
                description = ''
                  Cursor theme package. nixpkgs' module points the greeter at
                  `<package>/share/icons` but does not install it, so the config
                  below adds it to `environment.systemPackages`.
                '';
              };
            };
          };
        default = {};
        description = "Cursor used by the greeter.";
      };

      layout = lib.mkOption {
        type = lib.types.str;
        default = "us";
        description = ''
          Keyboard layout, mirroring the old
          `programs.niri.settings.output.<name>.xkb`-equivalent choice on the
          desktop host. Comma-separated for several layouts.
        '';
      };

      variant = lib.mkOption {
        type = lib.types.str;
        default = "";
        description = "XKB variant; empty leaves the layout default.";
      };

      options = lib.mkOption {
        type = lib.types.str;
        default = "compose:ralt";
        example = "grp:alt_shift_toggle,compose:ralt";
        description = ''
          Colon-prefixed, semicolon-separated XKB options — `compose:ralt` matches
          the `xkb.options` in `users/maj.nix` so Right Alt composes at the login
          screen exactly as it does in the session.
        '';
      };

      output = lib.mkOption {
        type = with lib.types;
          submodule {
            options = {
              name = lib.mkOption {
                type = nullOr str;
                default = null;
                example = "DP-3";
                description = ''
                  Pin the greeter to one connector or stable EDID identifier
                  instead of mirroring on every output.
                '';
              };

              layout = lib.mkOption {
                type = nullOr str;
                default = null;
                example = "DP-3:0,0; DP-4:440,1440";
                description = ''
                  Logical-pixel positions per output, semicolon-separated. Must
                  match the compositor layout or the cursor will not travel
                  between screens correctly.
                '';
              };

              scales = lib.mkOption {
                type = nullOr str;
                default = null;
                example = "DP-3:1; DP-4:1";
                description = "Per-output scale factors.";
              };

              scale = lib.mkOption {
                type = nullOr float;
                default = null;
                description = "Force one UI scale on every output.";
              };
            };
          };
        default = {};
        description = "Display geometry for the login screen (per host).";
      };

      faceIcon = lib.mkOption {
        type = lib.types.path;
        default = "${self}/media/.face.icon";
        description = ''
          Avatar installed into `/var/lib/AccountsService/icons` for every normal
          user. Avatars come from AccountsService and are independent of
          appearance sync, so this is the only way the greeter can show them.
        '';
      };

      u2f = lib.mkEnableOption "YubiKey PAM authentication at the login screen";

      settings = lib.mkOption {
        type = lib.types.attrsOf lib.types.anything;
        default = {};
        example = lib.literalExpression ''
          {
            idle.timeout = 120;
            auth.allow_empty_password = true;
            appearance.password_style = "random";
          }
        '';
        description = ''
          Escape hatch merged over the generated configuration, for the keys this
          module does not model (`[idle]`, `[auth]`, `[pointer]`,
          `[appearance.wallpapers.<connector>]`, …).
        '';
      };
    };

    config = lib.mkIf cfg.enable {
      assertions = [
        {
          assertion = !config.services.displayManager.sddm.enable;
          message = "my.login and services.displayManager.sddm cannot both be enabled.";
        }
        {
          assertion = !config.services.displayManager.gdm.enable;
          message = "my.login and services.displayManager.gdm cannot both be enabled.";
        }
        {
          assertion = cfg.user == null || lib.elem cfg.user normalUsers;
          message = "my.login.user = '${cfg.user}' is not a normal user on this host.";
        }
      ];

      services.displayManager.noctalia-greeter = {
        enable = true;

        # Lets the session push a palette to the greeter through `pkexec
        # noctalia-greeter-apply-appearance` without a password prompt: nixpkgs
        # generates a polkit rule scoped to the packaged helper, the root target
        # account and these users in active local sessions.
        passwordlessSyncUsers = normalUsers;

        cursorTheme = {
          package = cfg.cursor.package;
          name = cfg.cursor.theme;
        };

        settings = lib.recursiveUpdate settings cfg.settings;
      };

      # Greetd starts the greeter with a bare environment, and `env` entries from
      # `services.greetd.settings` are the only way to add to it:
      # `environment.sessionVariables` reaches login shells, not greetd's child.
      # The greeter discovers sessions by scanning $XDG_DATA_DIRS for
      # `share/wayland-sessions`, and nixpkgs puts the assembled `desktops`
      # directory there rather than in the system profile, so without this the
      # session list is empty and `[session] default = "niri"` cannot resolve.
      # (Same reasoning as nixpkgs' phrog greeter, which exports it in its
      # session command.)
      services.greetd.settings.default_session.env = [
        "XDG_DATA_DIRS=${config.services.displayManager.sessionData.desktops}/share:/run/current-system/sw/share"
      ];

      # The greeter is a wlroots client: it needs EGL. Most hosts get this from a
      # GPU module already, hence mkDefault.
      hardware.graphics.enable = lib.mkDefault true;

      # Avatars.
      services.accounts-daemon.enable = true;

      systemd.tmpfiles.rules =
        map (
          user: "C+ /var/lib/AccountsService/icons/${user} - - - - ${cfg.faceIcon}"
        )
        normalUsers;

      environment.etc = lib.listToAttrs (
        map (user: {
          name = "AccountsService/users/${user}";
          value.text = ''
            [User]
            Icon=/var/lib/AccountsService/icons/${user}
            SystemAccount=false
          '';
        })
        normalUsers
      );

      # The cursor theme path is only a lookup hint; the theme has to be installed.
      environment.systemPackages = [cfg.cursor.package];

      fonts.packages = [cfg.fontPackage];

      # greetd owns the login PAM conversation, so the keyring has to be unlocked
      # there rather than by a display manager helper. nixpkgs' niri module enables
      # `gnome.gnome-keyring`, so without this the vault/agent passwords stay
      # locked after a greeter login.
      security.pam.services.greetd = {
        enableGnomeKeyring = true;
        u2f.enable = cfg.u2f;
      };

      # Qt applications inside the session render through the Wayland platform
      # plugin. Carried over from the SDDM module, where it was needed by the
      # greeter itself; it is still the right default for a Wayland-only host.
      environment.variables.QT_QPA_PLATFORM = "wayland";
    };
  };
}
