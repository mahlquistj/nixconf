{inputs, ...}: {
  flake.homeModules.skwd-wall = {
    pkgs,
    lib,
    config,
    ...
  }: let
    packages =
      inputs.skwd-wall.packages.${pkgs.stdenv.hostPlatform.system};

    cfg = config.theme.skwd-wall;

    suite =
      [cfg.package]
      ++ lib.optional cfg.steamworks.enable packages.skwd-deck-steamworks
      ++ lib.optional cfg.drawing.enable packages.skwd-drawing-model;

    # What this module wants skwd to run with. A plain attrset rather than an
    # option default, so that `settings` overrides merge recursively instead of
    # replacing a whole subtree.
    declaredSettings = {
      # Matugen becomes the palette engine, but the command skwd runs is ours, so
      # the templates stay declared in Nix (theme.matugen.templates) while skwd
      # decides the wallpaper and the light/dark mode. `%path%` and `%mode%` are
      # substituted by skwd; the built-in it replaces is
      #   matugen -c %config% image %path% -t %scheme% -m %mode% ...
      # `general.*` and `features.*` are deliberately absent: skwd treats them as
      # preferences rather than look keys and drops them on import.
      theme =
        {
          authority = "skwd";
          engine = "matugen";
          policy = "wallpaper";
        }
        # With "auto" the mode is left to skwd entirely (its own day/night
        # handling), which is the whole point of passing the mode in.
        // lib.optionalAttrs (config.theme.colorScheme != "auto") {
          mode = config.theme.colorScheme;
        };

      # skwd's own matugen wiring. Overriding `command` makes it call our wrapper,
      # which reads the home-manager generated ~/.config/matugen/config.toml.
      matugen.command = "${lib.getExe config.theme.matugen.applyColors} %path% %mode%";

      # With an allowlist the picker below writes a single shader in before every
      # apply, so the daemon must not run its own random selection.
      transition =
        if cfg.transitions != {}
        then {
          enabled = true;
          presetTiming = false;
        }
        else {
          shader = "random";
          presetTiming = true;
          durationMs = 2000;
        };
    };

    settings = lib.recursiveUpdate declaredSettings cfg.settings;

    # A "look pack" is the only headless way to write skwd's config: `skwd-helm ui
    # set` requires the picker GUI, while `import` talks to the daemon. Leaving out
    # wallpaper/assets makes it a pure settings pack, so applying it never overrides
    # the current wallpaper.
    mkPack = name: overlay:
      pkgs.linkFarm "skwd-${name}" [
        {
          name = "manifest.json";
          path = pkgs.writeText "manifest.json" (builtins.toJSON {
            schema = 1;
            name = name;
            created_by = "nixconf";
            assets = [];
          });
        }
        {
          name = "config.overlay.json";
          path = pkgs.writeText "config.overlay.json" (builtins.toJSON overlay);
        }
      ];

    # skwd keeps exactly one shader in its config and `skwd-helm apply' has no
    # transition flag (unknown flags are ignored, not rejected), so a curated set is
    # expressed as one look pack per allowed shader.
    transitionPacks =
      lib.mapAttrs (
        name: duration:
          mkPack "transition-${name}" {
            transition = {
              enabled = true;
              shader = name;
              # null duration keeps the timing skwd authored for that shader.
              presetTiming = duration == null;
              durationMs =
                if duration == null
                then 2000
                else duration;
            };
          }
      )
      cfg.transitions;

    allowedTransitions = builtins.attrNames transitionPacks;

    picker = pkgs.writeShellScriptBin "skwd-random-wallpaper" ''
      set -euo pipefail

      helm="${cfg.package}/bin/skwd-helm"
      dir=${lib.escapeShellArg cfg.wallpaperDir}

      # Both lists come from theme.skwd-wall.transitions and stay index-aligned.
      shaders=(${lib.concatMapStringsSep " " lib.escapeShellArg allowedTransitions})
      packs=(${lib.concatMapStringsSep " " (n: toString transitionPacks.${n}) allowedTransitions})

      mapfile -t images < <(
        find "$dir" -maxdepth 1 -type f \
          \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \
             -o -iname '*.webp' -o -iname '*.mp4' -o -iname '*.webm' \)
      )

      if (( ''${#images[@]} == 0 )); then
        echo "skwd-random-wallpaper: no wallpapers under $dir" >&2
        exit 1
      fi

      image="''${images[$(( RANDOM % ''${#images[@]} ))]}"
      idx=$(( RANDOM % ''${#packs[@]} ))
      shader="''${shaders[$idx]}"
      pack="''${packs[$idx]}"

      "$helm" import "$pack" --merge > /dev/null
      "$helm" apply "$image" > /dev/null
      printf '%s  (%s)\n' "$image" "$shader"
    '';

    lookPack = mkPack "nixconf" settings;
  in {
    options.theme.skwd-wall = {
      enable = lib.mkEnableOption "Skwd-wall wallpaper management";

      package = lib.mkOption {
        type = lib.types.package;
        default = packages.default;
        description = "Skwd-wall package to use.";
      };

      steamworks.enable =
        lib.mkEnableOption "Steam Workshop integration";

      drawing.enable = lib.mkEnableOption "Skwd drawing model";

      transitions = lib.mkOption {
        type = lib.types.attrsOf (lib.types.nullOr lib.types.ints.unsigned);
        default = {};
        example = lib.literalExpression ''
          {
            fade = 800;
            photo-cutout = 1800;
            paper-heart = null; # keep skwd's authored timing
          }
        '';
        description = ''
          Transition shaders the picker may use, with a duration in milliseconds
          each. An empty set leaves the choice to skwd, which then picks any shader
          at random; a non-empty set installs `skwd-random-wallpaper', which applies
          a random wallpaper with one of these transitions.
        '';
      };

      wallpaperDir = lib.mkOption {
        type = lib.types.str;
        default = "${config.home.homeDirectory}/Pictures/Wallpapers";
        description = "Directory the picker selects wallpapers from.";
      };

      settings = lib.mkOption {
        type = lib.types.attrsOf lib.types.anything;
        default = {};
        description = ''
          Extra or overridden skwd configuration, merged recursively over the
          values this module declares and applied through a generated look pack.
        '';
      };

      # Read-only so it can be realised and inspected, or fed to
      # `skwd-helm import --dry-run` by hand.
      lookPack = lib.mkOption {
        type = lib.types.package;
        readOnly = true;
        default = lookPack;
        description = "Generated skwd look pack.";
      };

      transitionPacks = lib.mkOption {
        type = lib.types.attrsOf lib.types.package;
        readOnly = true;
        default = transitionPacks;
        description = "Generated look pack per allowed transition shader.";
      };

      pickerPackage = lib.mkOption {
        type = lib.types.nullOr lib.types.package;
        readOnly = true;
        default =
          if cfg.transitions != {}
          then picker
          else null;
        description = "The skwd-random-wallpaper script, if an allowlist is set.";
      };
    };

    config = lib.mkIf cfg.enable {
      assertions = [
        {
          assertion = config.theme.matugen.enable;
          message = ''
            theme.skwd-wall drives colours through theme.matugen.applyColors, so
            theme.matugen.enable must be set as well.
          '';
        }
      ];

      home.packages = suite ++ lib.optional (cfg.transitions != {}) picker;

      systemd.user.services.skwd-walld = {
        Unit = {
          Description = "Skwd-wall control daemon";
          Conflicts = ["skwd-daemon.service"];
          After = ["graphical-session.target"];
          PartOf = ["graphical-session.target"];
        };

        Service = {
          ExecStart = "${cfg.package}/bin/skwd-walld";
          Restart = "on-failure";

          # The daemon spawns the matugen command, so it has to be reachable.
          Environment = [
            "PATH=${lib.makeBinPath (suite ++ [config.theme.matugen.applyColors])}"
          ];
        };

        Install.WantedBy = ["graphical-session.target"];
      };

      # Skwd owns ~/.config/skwd-wall-v2/config.json and rewrites it from its own
      # GUI, so it cannot be a home-manager symlink: the daemon would lose the
      # ability to persist picker state. Importing the pack at login keeps the
      # declared values authoritative without freezing the rest of the file.
      systemd.user.services.skwd-config = {
        Unit = {
          Description = "Apply Nix-declared Skwd settings";
          After = ["skwd-walld.service"];
          Wants = ["skwd-walld.service"];
          PartOf = ["graphical-session.target"];
        };

        Service = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${cfg.package}/bin/skwd-helm import ${lookPack} --merge";
        };

        Install.WantedBy = ["graphical-session.target"];
      };
    };
  };
}
