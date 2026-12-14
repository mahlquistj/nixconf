{inputs, ...}: {
  flake = {
    homeModules.skwd-wall = {
      pkgs,
      lib,
      config,
      ...
    }: let
      packages =
        inputs.skwd-wall.packages.${pkgs.stdenv.hostPlatform.system};

      drawingModel = packages.skwd-drawing-model;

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

      # systemd does not expand a leading "~", and home-manager's xdg.cacheHome
      # defaults to "~/.cache", so resolve it against the real home directory.
      cacheRoot =
        if lib.hasPrefix "~" config.xdg.cacheHome
        then config.home.homeDirectory + lib.removePrefix "~" config.xdg.cacheHome
        else config.xdg.cacheHome;

      # skwd records the wallpaper it applied; ask the daemon first (per-output truth)
      # and fall back to its cached record when the daemon is not reachable.
      rethemeScript = pkgs.writeShellScript "skwd-retheme" ''
        set -uo pipefail

        cache="''${XDG_CACHE_HOME:-$HOME/.cache}/skwd-wall-v2"
        palette="$cache/colors.json"
        stamp="$cache/retheme-stamp"
        image=""

        # skwd records the wallpaper it applied; ask the daemon first (per-output
        # truth) and fall back to its cached record when the daemon is unreachable.
        resolve_image() {
          image=""
          if out=$(skwd-helm current --json 2>/dev/null); then
            image=$(printf '%s' "$out" | jq -r '.outputs[0].path // empty' 2>/dev/null || true)
          fi
          if [ -z "$image" ] && [ -f "$cache/last-applied.json" ]; then
            image=$(jq -r '.any.path // empty' "$cache/last-applied.json" 2>/dev/null || true)
          fi
        }

        if [ ! -f "$palette" ]; then
          echo "skwd-retheme: no skwd palette file yet, skipping" >&2
          exit 0
        fi

        # skwd rewrites colors.json on EVERY apply, including a re-apply of the
        # wallpaper that is already on screen, so a trigger alone does not mean the
        # colours changed. Compare the palette contents against the last run and do
        # nothing when they match: that is what stops a burst of picker invocations
        # from spawning a burst of Matugen generations.
        hash=$(cksum < "$palette" 2>/dev/null || echo "")
        if [ -n "$hash" ] && [ "$(cat "$stamp" 2>/dev/null || true)" = "$hash" ]; then
          exit 0
        fi

        # Generate, then settle. systemd refuses a start request that arrives while
        # the oneshot is still running, so without this the LAST change of a rapid
        # sequence is dropped and the palette ends up describing a wallpaper nobody
        # is looking at. Re-check after each pass and repeat only while it moves.
        #
        # No mode argument: apply-colors falls back to the theme it was built with.
        # matugen exits non-zero if ANY post_hook fails, and a hook can fail for
        # harmless reasons (spicetify apply before Spotify is backed up). The other
        # templates are still written, and letting the unit fail repeatedly trips its
        # start limit, which puts the .path unit in a permanent failed state and
        # silently stops all colour updates. So report the failure but succeed.
        for _ in 1 2 3 4 5; do
          resolve_image
          if [ -z "$image" ] || [ ! -f "$image" ]; then
            echo "skwd-retheme: no current wallpaper, skipping" >&2
            exit 0
          fi
          if ! apply-colors "$image"; then
            echo "skwd-retheme: colour generation reported a failure (see above)" >&2
          fi
          [ -n "$hash" ] && printf '%s' "$hash" > "$stamp"
          after=$(cksum < "$palette" 2>/dev/null || echo "")
          if [ -z "$after" ] || [ "$after" = "$hash" ]; then
            break
          fi
          hash="$after"
          sleep 1
        done
        exit 0
      '';

      picker = pkgs.writeShellScriptBin "skwd-random-wallpaper" ''
        set -euo pipefail

        helm="${cfg.package}/bin/skwd-helm"
        dir=${lib.escapeShellArg cfg.wallpaperDir}
        cache=${lib.escapeShellArg (cacheRoot + "/skwd-wall-v2")}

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

        # niri spawns this at session start, which can beat the daemon: skwd-helm
        # exits 3 when it cannot reach the socket, so wait for it before asking it
        # what is currently displayed.
        for _ in 1 2 3 4 5 6 7 8 9 10; do
          if "$helm" current > /dev/null 2>&1; then
            break
          fi
          sleep 1
        done

        # Re-picking the wallpaper that is already up is a wasted turn: skwd re-applies
        # the same image, the palette does not move and the transition shows nothing.
        # Ask the daemon for every output (they can differ) and fall back to skwd's own
        # record when it cannot be reached at all.
        current=""
        if out=$("$helm" current --json 2>/dev/null); then
          current=$(printf '%s' "$out" | jq -r '.outputs[]?.path // empty' 2>/dev/null || true)
        fi
        if [ -z "$current" ] && [ -f "$cache/last-applied.json" ]; then
          current=$(jq -r '(.any.path // empty), (.landscape.path // empty), (.portrait.path // empty)' "$cache/last-applied.json" 2>/dev/null || true)
        fi

        # The same file can be spelled more than one way (symlinked directory, relative
        # path), so compare resolved targets rather than strings.
        resolve() {
          realpath "$1" 2>/dev/null || printf '%s' "$1"
        }

        candidates=()
        for img in "''${images[@]}"; do
          duplicate=0
          target=$(resolve "$img")
          while IFS= read -r shown; do
            if [ -n "$shown" ] && [ "$(resolve "$shown")" = "$target" ]; then
              duplicate=1
              break
            fi
          done <<< "$current"
          if (( duplicate == 0 )); then
            candidates+=("$img")
          fi
        done

        # A one-image library, or a daemon reporting everything we own, leaves no
        # alternative: fall back to the full list instead of refusing to run.
        if (( ''${#candidates[@]} == 0 )); then
          candidates=("''${images[@]}")
        fi

        image="''${candidates[$(( RANDOM % ''${#candidates[@]} ))]}"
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

        xdg.dataFile."skwd-drawing-model".source =
          lib.mkIf cfg.drawing.enable
          "${drawingModel}/share/skwd-deck/models/drawing";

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

            # skwd probes for a `matugen` binary before it will use the matugen
            # engine at all - without it the log reads "theme backend 'matugen'
            # unavailable, falling back to native" and no palette is ever generated.
            # It then spawns `matugen.command` from this environment, so dconf (which
            # apply-colors calls) has to be reachable too, along with the coreutils
            # and setuid pkexec that the matugen post_hooks depend on.
            Environment =
              [
                "PATH=${
                  lib.makeBinPath (
                    suite
                    ++ [
                      pkgs.matugen
                      pkgs.dconf
                      pkgs.coreutils
                      config.theme.matugen.applyColors
                    ]
                  )
                }:/run/wrappers/bin"
              ]
              ++ lib.optionals (config.theme.skwd-wall.drawing.enable or false) ["SKWD_DRAWING_HOME=${drawingModel}/share/skwd-deck/models/drawing"];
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
            Wants = ["skwd-walld.service"];
            PartOf = ["graphical-session.target"];
          };

          Service = {
            Type = "oneshot";
            RemainAfterExit = true;

            # Deliberately no `After=skwd-walld.service`: skwd-walld is
            # After=graphical-session.target and the target ends up ordered after
            # this unit, so that edge closed a cycle and systemd deleted the job at
            # session start (`Found ordering cycle: skwd-config ... deleted to break
            # ordering cycle`). `skwd-helm import` exits 3 when the daemon is
            # unreachable, so poll for it instead of ordering against it.
            ExecStart = ''
              ${pkgs.bash}/bin/bash -c 'for i in {1..20}; do ${cfg.package}/bin/skwd-helm import ${lookPack} --merge && exit 0; sleep 1; done; exit 1'
            '';
          };

          Install.WantedBy = ["graphical-session.target"];
        };

        # ---------------------------------------------------------------------------
        # Colour bridge (workaround for a missing Skwd feature)
        # ---------------------------------------------------------------------------
        # TODO(skwd): upstream lacks the hook this pipeline actually needs.
        #
        # The intent was for the daemon to *call* our template pipeline whenever it
        # changes the wallpaper. skwd 1.0.0-beta.29 parses settings for that and even
        # accepts them through `skwd-helm import`, but never acts on any of them:
        #
        #   matugen.command         accepted; used only as the path to the matugen
        #                           binary, not as an overridable command
        #   matugen.externalCommand accepted by import, ignored at runtime
        #   externalMatugenCommand  present in config.json (null), ignored
        #   theme.authority=external accepted by import, changes nothing
        #
        # The journal shows why. Every apply logs
        #
        #   matugen ok for <wallpaper> (--source-color-index 0)
        #
        # which is skwd's own built-in command template
        #   matugen -c %config% image %path% -t %scheme% -m %mode% --source-color-index %index%
        # and the %config% it passes is ~/.cache/skwd-wall-v2/matugen/config.toml,
        # whose [templates] section is empty. So matugen only regenerates skwd's own
        # palette; none of the Nix-registered templates (kitty, gtk, qt, btop,
        # spicetify, starship, the greeter) are ever rendered from ~/.config/matugen.
        #
        # Feature request, for the GitHub issue: when theme.engine = matugen, honour an
        # external colour command (or an external matugen config / template directory)
        # so an outside source of truth such as a Nix-managed ~/.config/matugen can own
        # the generated files instead of the vendored template set.
        #
        # Meanwhile: skwd does rewrite its palette on every change, so watch that file
        # and retheme from the wallpaper it resolved. Fully declarative; the only cost
        # is one extra matugen run per change.
        systemd.user.paths.skwd-retheme = {
          Unit = {
            Description = "Watch the Skwd palette for wallpaper changes";
          };

          # systemd.path(5): TriggerLimit* are [Path] options, not [Unit] ones. In
          # [Unit] systemd logs "Unknown key 'TriggerLimitBurst' ... ignoring" and
          # silently keeps the defaults (2s / 200 triggers). Hitting the limit puts
          # the unit in a failed state and it stops watching the paths until it is
          # restarted, so this is deliberately generous rather than tight: one
          # wallpaper change is one trigger, and apply-colors never rewrites
          # colors.json, so there is no feedback loop to protect against.
          Path = {
            PathChanged = "${cacheRoot}/skwd-wall-v2/colors.json";
            Unit = "skwd-retheme.service";
            TriggerLimitIntervalSec = "30s";
            TriggerLimitBurst = "60";
          };

          Install.WantedBy = ["graphical-session.target"];
        };

        systemd.user.services.skwd-retheme = {
          Unit = {
            Description = "Regenerate Nix-owned Matugen colours";

            # The user manager's default start rate limit is DefaultStartLimitBurst=5
            # per 10s (see `systemctl --user show -p DefaultStartLimitBurst`), and
            # rapid wallpaper changes trigger the path unit much faster than that:
            # five starts in four seconds pushed the SERVICE into 'start-limit-hit',
            # which then marked the .path unit failed with 'unit-start-limit-hit' and
            # stopped it watching for good. The script is idempotent and self-settling
            # now, so a generous ceiling is the right trade -- a silently dead watcher
            # is far worse than a few extra Matugen runs.
            StartLimitIntervalSec = "60s";
            StartLimitBurst = "512";
          };

          Service = {
            Type = "oneshot";

            # The unit's PATH is inherited by every matugen post_hook, and those
            # scripts are plain bash: login-greeter-sync needs rm/cp/mkdir/timeout
            # plus pkexec from the setuid wrappers. Without coreutils they die with
            # exit 127 ("rm: command not found") while matugen itself still prints a
            # normal palette run, so the failure is easy to miss.
            #
            # starship no longer needs a hook here: its palette is terminal colour
            # indices baked into settings, so kitty resolves it at draw time.
            Environment = "PATH=${
              lib.makeBinPath [
                pkgs.jq
                pkgs.coreutils
                cfg.package
                config.theme.matugen.applyColors
              ]
            }:/run/wrappers/bin";

            ExecStart = rethemeScript;
          };
        };
      };
    };
  };
}
