# quickshell: a QtQuick/QML desktop-shell toolkit (https://quickshell.org).
#
# What this is and what it is *not*:
#
# * quickshell is **not a compositor**. It runs *inside* niri as a layer-shell
#   client and provides the shell chrome: bar, launcher overlay, OSDs,
#   notifications. Windows/tiling/keybinds stay in `modules/desktop/niri.nix`.
# * The QML lives in the user config dir (`~/.config/quickshell/`), assembled
#   from the `my.quickshell.files` option. Every widget added later is just
#   more entries in that attrset, so feature modules (bar, osd, notifications)
#   can each contribute their own `.qml` files without anyone editing a single
#   monolithic config.
# * nixpkgs ships `pkgs.quickshell` (0.3.x); home-manager ships a thin
#   `programs.quickshell` module (package + systemd unit). We wrap that and put
#   our own options in front, same as the rest of the flake. The starter config
#   targets the 0.3 API (`Scope`, `Variants`, `SystemClock`).
#
# Theming (matugen):
#
# * `theme.matugen.templates.quickshell` renders
#   `modules/templates/quickshell-colors.json` into
#   `~/.config/quickshell/colors.json` on every `apply-colors` run (the skwd
#   daemon at wallpaper change, or by hand). So the palette pipeline is:
#   wallpaper -> matugen -> colors.json -> `Colors` singleton -> every binding.
# * `Colors.qml` is a singleton wrapping a `FileView` + `JsonAdapter`: it
#   watches colors.json and re-emits the roles as QML properties, so a palette
#   change repaints the running shell *without a restart*. quickshell
#   additionally live-reloads the QML itself when config files change.
# * Before the first `apply-colors` run colors.json does not exist; the
#   JsonAdapter defaults (a static dark palette) then act as the fallback, so
#   the shell is never unstyled — `Colors.loaded` reports which is in effect.
#
# QML language server (qmlls):
#
# * The whole editor setup upstream asks for is one file: an *empty*
#   `.qmlls.ini` seeded next to `shell.qml` (`touch
#   ~/.config/quickshell/.qmlls.ini`, once). Quickshell then owns that path:
#   on every shell start/reload it regenerates its managed config in the
#   runtime vfs (engine import paths + a `qs` symlink mirror of the config
#   tree with synthesized qmldirs) and replaces the seed with a symlink to
#   it. `modules/programs/neovim.nix` pins qmlls's `root_dir` to this config
#   dir so Neovim actually finds the file. Home-manager deliberately does
#   *not* manage `.qmlls.ini` -- it is runtime state, and an untracked file
#   in the config dir is ignored by activation (like `colors.json`).
# * Consequence of the config living behind store symlinks: the mirror (and
#   hence cross-file navigation and new-file visibility) reflects the last
#   switch, not the working tree; edits to the open buffer are live. Run the
#   shell from the repo (`qs -p ~/nixconf/modules/shells/quickshell`, after
#   seeding a .qmlls.ini *there*) and the mirror tracks the working tree.
#
# Deliberate non-choices:
#
# * No upstream flake input (quickshell publishes one with an overlay + its own
#   hm module). nixpkgs' package is new enough; add the input only when we need
#   a feature newer than what unstable carries.
# * `programs.quickshell.activeConfig` stays null: the files land directly in
#   `~/.config/quickshell/`, so `qs` picks them up as the "default" config.
{
  ...
}:
{
  flake = {
    # System half: quickshell itself is a user-session thing, but the D-Bus
    # services its support libraries talk to belong to NixOS. Importing this
    # module is the host's way of saying "this machine runs shell setups that
    # may need those services"; there is no master enable, the sub-options
    # themselves are the switches.
    nixosModules.quickshell = {
      config,
      lib,
      ...
    }:
    {
      options.my.quickshell = {
        powerProfiles = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            Enable power-profiles-daemon, which Quickshell's
            `org.quickshell.powerprofiles` module (performance profile menu)
            talks to over D-Bus. Harmless on a desktop with no battery.
          '';
        };

        upower = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = ''
            Enable upower for `org.quickshell.upower` (battery percentage on
            laptops). Off by default: this host has no battery.
          '';
        };
      };

      config = {
        services.power-profiles-daemon.enable = config.my.quickshell.powerProfiles;
        services.upower.enable = config.my.quickshell.upower;

        # Portal-backed screenshot / screen-capture for future widgets reuses
        # niri's portal setup (`nixosModules.niri`); nothing to add here yet.
      };
    };

    # Session half: the actual shell — package, generated QML config, service.
    homeModules.quickshell = {
      pkgs,
      config,
      lib,
      ...
    }:
    let
      cfg = config.my.quickshell;
      # The starter shell ships as plain QML files next to this module — inlined
      # here they would swamp the thing. All *.qml under ./quickshell/ are
      # collected recursively, so adding a widget is just dropping the file in
      # (subdirs included; the layout mirrors into ~/.config/quickshell/ so
      # `import qs.widgets.parts` keeps working). Two caveats:
      #   - the flake source only carries tracked/staged files: `git add` new
      #     .qml files or they silently vanish from the installed shell;
      #   - non-QML entries (notably the dev colors.json) are deliberately
      #     excluded, so the whole directory must not be linked: matugen owns
      #     the live ~/.config/quickshell/colors.json and a store symlink or
      #     home-manager file at that path would collide with it.
      # Same-key assignments at higher priority in `my.quickshell.files` still
      # override individual entries.
      starterFiles = let
        root = ./quickshell;
        walk = dir: prefix:
          lib.concatMap (entry:
            let
              path = dir + "/${entry.name}";
            in
              if entry.type == "directory" then
                walk path "${prefix}${entry.name}/"
              else if lib.hasSuffix ".qml" entry.name then
                [{ name = "quickshell/${prefix}${entry.name}"; value = path; }]
              else
                []
          ) (lib.attrsets.mapAttrsToList (name: type: { inherit name type; }) (builtins.readDir dir));
      in
        builtins.listToAttrs (walk root "");
    in
    {
      options.my.quickshell = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            Whether this user runs the quickshell session shell. Per-user by
            design: import `homeModules.quickshell` into the user profile (the
            shared `homeModules.maj` already does) and it is live; a user who
            does not want the shell sets `my.quickshell.enable = false`.
          '';
        };

        package = lib.mkPackageOption pkgs "quickshell" { };

        files = lib.mkOption {
          type = with lib.types; attrsOf (either path str);
          default = { };
          description = ''
            QML sources for the shell config, written into the config home as
            `xdg.configFile` entries. Values are either strings (written
            inline) or paths (symlinked from the store). Keys are relative
            paths and must start with `quickshell/`.
          '';
        };

        autostart = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            Start quickshell as a systemd user service. Disable when testing
            by hand (`qs` from a terminal) to avoid the unit respawning it.
          '';
        };

        systemdTarget = lib.mkOption {
          type = lib.types.str;
          default = config.wayland.systemd.target;
          defaultText = lib.literalExpression "config.wayland.systemd.target";
          example = "niri-session.target";
          description = "Systemd target that starts the quickshell service.";
        };

        reloadOnSwitch = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            Ask the running shell to live-reload when a rebuild changes any of
            its config files. Home-manager swaps symlinks, which quickshell's
            file watcher does not notice (it follows the old target), so each
            config file's `onChange` hook calls the `shell` IpcHandler shipped
            in the starter `shell.qml` (`Quickshell.reload(false)`). Requires
            that handler to exist; disable it if you replace shell.qml
            wholesale, or restart the unit instead:
            `systemctl --user restart quickshell`.
          '';
        };
      };

      config = lib.mkIf cfg.enable {
        # Register the palette template with the shared matugen pipeline
        # (`homeModules.matugen`): rendered into colors.json next to the QML on
        # every apply-colors run. Guarded because a profile could disable
        # matugen; without the file the shell still runs on its fallback
        # palette (see Colors.qml defaults).
        theme.matugen.templates = lib.optionalAttrs config.theme.matugen.enable {
          quickshell = {
            source = ../templates/quickshell-colors.json;
            output_path = "${config.xdg.configHome}/quickshell/colors.json";
          };
        };

        # M3 has no success role; matugen's custom_colors derives the whole
        # harmonised family (success/on_success/*_container) from this seed.
        # mkOptionDefault so any profile can pin a different green.
        theme.matugen.customColors = lib.optionalAttrs config.theme.matugen.enable {
          success = lib.mkOptionDefault "#2E7D32";
          warning = lib.mkOptionDefault "#F9A825";
        };

        # The upstream hm module gives us the package and the service unit;
        # our option namespace controls it so the config stays flake-style.
        programs.quickshell = {
          inherit (cfg) package;
          enable = true;
          systemd = {
            enable = cfg.autostart;
            target = cfg.systemdTarget;
          };
        };

        # Assemble the config dir. `my.quickshell.files` carries the
        # mkDefault'd starter set (below), user widget modules, and overrides —
        # same option, layered per widget with normal merge priority.
        my.quickshell.files = lib.mkDefault starterFiles;

        xdg.configFile = lib.mapAttrs (
          name: value:
            let
              entry = if lib.isPath value then { source = value; } else { text = value; };
            in
            entry
            // lib.optionalAttrs cfg.reloadOnSwitch {
              # Runs only when this file actually changed at activation. The
              # ipc call is best-effort: no shell running yet (first switch,
              # autostart off) must not fail the whole activation.
              onChange = "${lib.getExe cfg.package} ipc --any-display call shell reload || true";
            }
        ) cfg.files;

        assertions = [
          {
            assertion =
              let
                bad = lib.filterAttrs (n: _: !lib.hasPrefix "quickshell/" n) cfg.files;
              in
              bad == { };
            message = "Every key in my.quickshell.files must start with 'quickshell/'.";
          }
        ];
      };
    };
  };
}
