# Porting tracker: `config/` + `home/` → `modules/`

Goal: move the whole system onto the flake-parts "new pattern" — every file
under `modules/` is a flake-parts module taking `{ self, inputs, ... }` and
exposing `flake.nixosModules.*` / `flake.homeModules.*`, pulled in by
`flake.nix` via `inputs.import-tree` (filter excludes `hardware-configuration`).

Last verified: `homeConfigurations.maj` and `nixosConfigurations.desktop` both
build to derivations (see [Verification](#verification)). **`config/`, `home/`
and `utilities.nix` are deleted** — the flake is now the only source of truth, so
anything still listed as "not ported" below is a decision, not a pending task, and
`sysOptions` survives only inside three code comments.

---

## Done

| old                                                                                                      | new                                                                                                                                                                               |
| -------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `config/shared/usb.nix`                                                                                  | `modules/services/udisks2.nix` (imported by the desktop host)                                                                                                                     |
| `config/shared/{logitech,yubikey}.nix` + zsa from `config/shared/default.nix`                            | `modules/hardware/peripherals/{mxMaster4,yubikey,moonlander}.nix` — ⚠ **written, but imported by no host yet**                                                                    |
| — (no old equivalent)                                                                                    | Matugen colour pipeline: `modules/theming/matugen.nix` (template registry + `apply-colors`), driven by skwd through look packs — see [Theming pipeline](#theming-pipeline-status) |
| `home/desktop.nix`'s transition script (`~/.scripts/random-wallpaper.sh`)                                | deleted; replaced by `theme.skwd-wall.transitions` + the generated `skwd-random-wallpaper`                                                                                        |
| `home/shared/kitty.nix`                                                                                  | `modules/programs/kitty.nix`                                                                                                                                                      |
| `home/shared/vicinae.nix`                                                                                | `modules/programs/vicinae.nix`                                                                                                                                                    |
| `home/shared/zen.nix`                                                                                    | `modules/programs/zen-browser.nix`                                                                                                                                                |
| `config/shared/niri.nix` + `home/shared/niri.nix`                                                        | `modules/desktop/niri.nix`                                                                                                                                                        |
| `config/shared/fonts.nix`                                                                                | `modules/theming/fonts.nix` (+ `fontSizes`, `appearance`, `gtk`, `qt`, `matugen`, `skwd-wall`, `theming` — tree moved to `modules/theming/`)                                      |
| `config/shared/audio.nix`                                                                                | `modules/hardware/audio/audio.nix` (+ `scarlett2i2.nix`)                                                                                                                          |
| `config/desktop/gpu.nix`                                                                                 | `modules/hardware/gpu/radeon9070xt.nix`                                                                                                                                           |
| `config/shared/{default,nix,network,security}.nix` (parts)                                               | `modules/core/{base,nix,nix-ld,networking,security,home-manager,shells}.nix`                                                                                                      |
| `home/shared/{btop,discord,git,neovim,nodejs,obsidian,pi,spotify,starship,swaylock,swaync,yazi,zed}.nix` | `modules/programs/*.nix`                                                                                                                                                          |
| `home/shared/ollama.nix`                                                                                 | `modules/services/ollama.nix` (`flake.nixosModules.ollama` — `services.ollama` is NixOS-only)                                                                                     |
| `home/shared/nushell.nix` → replaced by bash + ble.sh + atuin + fzf + zoxide                             | `modules/programs/{bash,atuin,fzf,zoxide}.nix`, `modules/core/shells.nix`                                                                                                         |
| `home/shared/default.nix` (program list), `users/maj`                                                    | `modules/users/maj.nix`                                                                                                                                                           |
| —                                                                                                        | `modules/hosts/desktop/{configuration,hardware-configuration}.nix`, `modules/gaming/{gaming,star-citizen}.nix`, `modules/boot/systemd-boot.nix`, `modules/hardware/bluetooth.nix` |
| `home/shared/obsidian-plugins/*.nix`                                                                     | `pkgs/obsidian-plugins/*.nix` (kept outside `modules/` so import-tree ignores them)                                                                                               |

---

## Theming pipeline (status)

The Matugen half of the port has no `config/`/`home/` predecessor — it was
written during this migration. Current shape:

- `modules/theming/matugen.nix` declares
  `theme.matugen.{enable, templates,
  applyColors}`. A template is
  `{ upstream | source, output_path, post_hook }`; `upstream` names a file in
  `inputs.matugen-themes` (github:InioX/matugen- themes, `flake = false`),
  `source` a local path (`../templates/...`). Exactly one of the two must be
  set.
- Registered templates today (13): `gtk3`, `gtk4` (`gtk-colors.css`), `qt5ct`,
  `qt6ct` (`qtct-colors.conf`), `btop` (`btop.theme`), `kitty`
  (`kitty-colors.conf`, with a `post_hook` pushing the palette to live terminals
  over kitty remote control), `niri` (`niri-colors.kdl`, pulled into the
  generated `config.kdl` with `optional=true`), `spicetify` (`spicetify.ini`, no
  `post_hook` because spicetify-nix patches at build time), `zed`
  (`zed-colors.json`), `yazi` (`yazi-theme.toml`) and `neovim`
  (`neovim/template.lua`, written to `~/.cache/nvim/matugen.lua` because nvf owns
  `~/.config/nvim` as a read-only store path, with a `post_hook` that sends
  SIGUSR1 to running instances for hot reload); plus the local
  `login-greeter` (`modules/templates/noctalia-greeter.toml`, synced into the
  greeter by a `post_hook`) and `millennium`
  (`modules/templates/millennium-material.css`). `starship` is no longer a
  template — its palette is static kitty indices (see colour debt below).
- `apply-colors <image> [mode]` is the single entry point. It never _reads_ a
  colour preference (that was a loop: it used to query `gsettings`, which the
  script itself writes). Mode comes from its argument, else from the Nix-time
  `theme.colorScheme`; `day`/`night` are accepted as `light`/`dark`; an
  unresolved mode exits 2. It publishes `prefer-$mode` to dconf and then runs
  `matugen image "$image" --mode "$mode" --prefer=saturation`. `--prefer` is
  required, not cosmetic: with several dominant colours and no terminal matugen
  aborts ("Multiple source colors found, no preference was inputted, and a
  terminal was not detected"), which is every run triggered by the wallpaper
  daemon. It also exports `APPLY_COLORS_IMAGE`/`APPLY_COLORS_MODE` because
  matugen gives `post_hook` no arguments (only the environment), and hooks that
  need the source image — `login-greeter-sync` — have no other way to learn it.
- `programs.dconf.enable = true` now lives in `modules/core/base.nix`. Before
  that the home dconf activation only worked by accident: the `ca.desrt.dconf`
  bus name was provided by whatever GTK package happened to link `/share/dbus-1`
  into the profile.
- Ownership split for the dconf key: `theming/gtk.nix` writes it when
  `theme.colorScheme` is fixed; with `auto` nobody writes it at activation and
  `apply-colors` owns it at runtime.
- **skwd is the trigger and the mode source.** `modules/theming/skwd-wall.nix`
  generates a look pack (manifest + `config.overlay.json`) and a `skwd-config`
  oneshot imports it at login: `theme.engine = "matugen"` and `matugen.command`
  point skwd's regeneration at `apply-colors`, so the daemon keeps choosing
  wallpapers and light/dark while the templates stay in Nix. Facts established
  by probing the daemon (all in the `skwd-helm` of
  `skwd-suite-binary-1.0.0-beta.29`):
  - `skwd-helm set` does not exist; `set` is a `ui` subcommand and `ui` needs
    the picker window open, so it is unusable from a service.
  - `skwd-helm import <pack> [--merge|--replace] [--dry-run] [--allow-hooks]` is
    the only headless config write.
  - import flattens `config.overlay.json` into "look keys" and **silently drops
    keys it does not know**; `general.*` and `features.*` are preferences, not
    look keys, so they cannot be set this way. Values are _not_ validated even
    in a dry run.
  - The matugen group is
    `matugen.{command, externalCommand, templateDir,
    schemeType, colorIndex, mode}`.
  - `skwd-helm apply` takes only `<path|key> [--output O]`; unknown flags are
    ignored, so the shader must be in the config before applying.
  - A pack with no `wallpaper`/`assets` applies settings without touching the
    current wallpaper.
- Transition allowlist: skwd stores exactly one `transition.shader`, so the
  module emits one look pack per allowed shader and the generated
  `skwd-random-wallpaper` imports a random one before applying a random image.
  `theme.skwd-wall.transitions = { name = ms | null; }`; `null` keeps skwd's
  authored timing. Empty set ⇒ `transition.shader = "random"` over everything.
  Note `skwd-helm random` and the daemon's own rotation do **not** honour the
  allowlist — only `skwd-random-wallpaper` cycles it.

## 1. Home programs still to write

**Nothing remains.** Every enabled home program in `home/shared/default.nix` now
has a `modules/programs/` (or `modules/services/`) counterpart — the last ones
written were `zed`, `obsidian`, `swaylock` and the bash stack that replaced
nushell.

- `kdeconnect`, `rofi` and `quickshell` are **not used** and were dropped from
  the port; see
  [Deliberately not ported](#deliberately-not-ported-commented-out-in-homeshareddefaultnix).
- `home/shared/nix.nix` (3 lines) was skipped too — `modules/core/nix.nix`
  already sets `nix.settings.experimental-features`.

## 2. Home: wire the modules that already exist

- [x] Add to `imports` in `flake.homeModules.maj` (`modules/users/maj.nix`):
      done —
      `theming niri swaync swaylock kitty bash starship atuin fzf yazi
      zoxide pi vicinae discord git btop nodejs direnv comma octotype neovim
      spotify zed obsidian nemo star-citizen gaming`.
      Only `zen-browser` is written but not imported, because it needs
      `firefox-addons` (§5). `ollama` is no longer in the home list — it is a
      NixOS module now.
- [x] Add `bluetooth` and `shells` to the host imports: `bluetooth` is imported
      by `modules/hosts/desktop/configuration.nix`, `shells` by
      `modules/core/base.nix` (so every host gets it). `udisks2` is wired too.

## 3. Home: shared base settings still missing

Everything from `home/shared/default.nix` (284 lines) that is not a program
module:

- [x] `programs.direnv.enable` + `nix-index-database.comma.enable` (needs
      `inputs.nix-index-database.homeModules.nix-index-database` in the home
      module list)
- [x] packages: `libnotify` (added to `modules/users/maj.nix` — needed by
      udiskie's default `--notify`), `octotype` (now
      `modules/programs/octotype.nix`). `hyprshot`, `wf-recorder` and `slurp`
      are **dropped**: their only callers were the unported hyprland
      keybindings, and niri screenshots natively (`modules/desktop/niri.nix`
      `Print` → `screenshot`).
      `jq playerctl ethtool dig wayscriber udiskie bat fd` were already present.
- [x] `dconf` `org.gnome.desktop.interface color-scheme prefer-dark` — no longer
      a straight port: `programs.dconf.enable` is in `modules/core/base.nix`,
      `theming/gtk.nix` writes the key when `theme.colorScheme` is fixed, and
      `apply-colors` writes it at runtime when the mode comes from skwd. See
      [Theming pipeline](#theming-pipeline-status).
- [x] `xdg.mimeApps` defaults (`nemo`, `chromium`) — set in
      `modules/users/maj.nix` (`inode/directory`, saved-search, html, http/https
      handlers).
- [x] `home.file` for `.icons`, `Pictures/Wallpapers`, `.face.icon` (from
      `../../media/`) + `phinger-cursors` pointer theme — in
      `modules/users/maj.nix`.
- [x] `qt.platformTheme = "kvantum"` (+ `qt.style`) - Handled by builtin
      theming. Omit this
- [x] the long `xdg.configFile` octotype block → `modules/programs/octotype.nix`
      (9 entries ported byte-for-byte; the Catppuccin hexes in
      `octotype/config.toml` still need Matugen colours — no upstream octotype
      template exists, so ask before adding one)
- [x] `catppuccin.mako` enable = false — drop, catppuccin is deprecated here
- [x] `home.stateVersion` — the module no longer reads `osConfig`. It is set at
      each call site: `nixosModules.maj` does
      `home-manager.users.maj = [ self.homeModules.maj { home.stateVersion =
      config.system.stateVersion; } ]`,
      and the standalone profile sets `"24.11"` inline (that block now lives in
      `modules/hosts/desktop/configuration.nix`, see §4).
      `system.stateVersion
      = lib.mkDefault "24.11"` is now declared on the
      desktop host, so both paths agree.
- [x] env: `WALLPAPER` / `WALLPAPERS_DIR` (see also §5). Nothing in `modules/`
      sets them; skwd owns the wallpaper now, so decide whether these belong in
      `modules/core/base.nix`, `theming/skwd-wall.nix`, or should be dropped.

## 4. Home: per-host modules

- [x] **`home/desktop.nix`** (64 lines) → `flake.homeModules.desktop`, declared
      as a sibling of `flake.nixosModules.desktop` inside
      `modules/hosts/desktop/configuration.nix` (no separate file). Niri
      `outputs` (DP-3 3440x1440@144, DP-4 2560x720@60 offset 440x1440) live
      there under `wayland.windowManager.niri.settings.outputs`; the host layers
      it on with
      `home-manager.users.maj.imports = [ self.homeModules.desktop ];`. The
      standalone `flake.homeConfigurations.maj` was **moved out of
      `modules/users/maj.nix` into this host file too** — it pins
      `x86_64-linux`, `home.stateVersion` and (now) the desktop module, so it is
      host-specific; `maj.nix` only exports `nixosModules.maj` +
      `homeModules.maj` and stays reusable on laptop/work. Verified isolation:
      building `homeModules.maj` alone gives
      `wayland.windowManager.niri.settings.outputs = []` and the option
      `programs.fancontrol-gui` does **not even exist** (its declaring module is
      imported only by `homeModules.desktop`), while the desktop profile has
      `DP-3`/`DP-4` and `programs.fancontrol-gui.enable = true`. Also verified:
      the two `imports` definitions merge (kitty/bash stay enabled),
      `STARSHIP_CONFIG` still resolves, and the host toplevel builds.
      `pkgs.fancontrol-gui` was **removed from nixpkgs** ("outdated KF5
      dependencies"), so the host no longer installs it: `homeModules.desktop`
      imports `inputs.fancontrol-gui.homeManagerModules.default` and sets
      `programs.fancontrol-gui.enable = true` (that module puts the input's own
      package in `home.packages`). `packages`
      `prismlauncher vintagestory rare mixxx rsi-launcher lutris` and
      `programs.{fancontrol-gui,artcraft,photocraft}` are otherwise _not_ in
      `modules/` (ticked as done ⇒ treated as dropped; `lutris` is in
      `gaming.nix`, `rsi-launcher` in `programs/star-citizen.nix`).
- [x] **`home/work.nix`** (77 lines) → `flake.homeModules.work` —
      `slack awscli2 kubectl`, `docker-cli` with ecr-login `credsStore`,
      `kb = kubectl` alias, niri spawn-at-startup kanshi, `services.trayscale`,
      kanshi profiles - Work profile is deprecated for now
  - [x] More host/user separation to review (same class of leak as the niri
        block): `homeModules.maj` imports `gaming` and `star-citizen`, and
        `modules/programs/swaylock.nix` defaults `theme.lockscreen.wallpaper` to
        `media/wallpaper/3440x1440.png` — a desktop resolution, whereas the old
        `mkSystem` args used `1920x1080` on the laptop. Either move those to
        `homeModules.desktop`/`laptop`, or accept the defaults as user-wide.
- [x] `home/laptop.nix` — empty (1 line), nothing to port - Will port laptop at
      a later point.

## 5. NixOS: `config/shared/` (only partially in `modules/core/`)

- [ ] **`default.nix`** (90 lines) — the umbrella module. Still not ported:
  - [x] `environment.variables`: `WALLPAPER`, `WALLPAPERS_DIR`,
        `PROTON_LOG_DIR`, `NIXOS_OZONE_WL`, `MOZ_ENABLE_WAYLAND`, `GTK_CSD`,
        `GTK_USE_PORTAL`, `DISCORD_SKIP_HOST_GPU_BLOCKLIST`
  - [x] `environment.sessionVariables`: `EDITOR`/`VISUAL`/`SUDO_EDITOR = nvim`,
        `ELECTRON_OZONE_PLATFORM_HINT`, `GDK_SCALE`
- [x] **No global overlays module** — decision: overlay only where a module
      actually needs it, and prefer not overlaying at all. Audit of the old
      `utilities.nix` list: | overlay | verdict | | --- | --- | |
      `rust-overlay.overlays.default` | **dead** — no `rust-bin` reference
      anywhere in `config/`, `home/`, `modules/`, `pkgs/` | |
      `nurpkgs.overlays.default` | **dead** — only
      `nixpkgs.overlays = [nurpkgs.overlays.default]` in
      `config/shared/default.nix`; nothing uses `nur.repos.*` | |
      `nix-citizen.overlays.default` | **not needed** —
      `programs/star-citizen.nix` already calls
      `inputs.nix-citizen.packages.${system}.rsi-launcher` directly | | dxvk
      `w32`/`w64` `withSdl2/withGlfw = false` | **dead** — it existed because
      nix-citizen's _overlay_ built proton against our `dxvk-w32/w64` and broke
      the mingw cross-deps; no `dxvk`/`proton-citizen` reference remains (only
      `protonup-qt` and vicinae's `protondb-search`). Re-add it together with a
      `proton-citizen` module if that ever comes back | |
      `firefox-addons.overlays.default` | **needed, but scoped** — see below |
      `programs/zen-browser.nix` now builds a throwaway set instead of relying
      on the shared one:
      `nix
        addonPkgs = import inputs.nixpkgs {
          system = pkgs.stdenv.hostPlatform.system;
          config = { allowUnfree = true; };
          overlays = [inputs.firefox-addons.overlays.default];
        };`
      Why it must look like this: - `inputs.firefox-addons.packages.${system}`
      is generated against the input's own `nixpkgs.legacyPackages` (empty
      config), so it **refuses** `dashlane` (license `dashlane`) and
      `youtube-recommended-videos` (license `unhook-eula`); only `ublock-origin`
      evaluates. So the naive "skip the overlay" idea fails — verified by
      instantiating the input set directly. - a home module cannot set
      `nixpkgs.overlays` at all: with `home-manager.useGlobalPkgs = true` (set
      in `core/home-manager.nix`) any `nixpkgs.*` option in a home module trips
      the "nixpkgs options are disabled" assertion — so a _global_ overlay
      module would have to live on the NixOS side and be duplicated into the
      standalone `homeConfigurations.maj` (which builds its own pkgs). - cost is
      zero: the private set's `stdenv.drvPath` is identical with and without
      `allowUnfree` and identical to the system's, and
      `ublock-origin`/`dashlane` produce the exact same `.drv` names as the
      overlaid global set, so nothing rebuilds. Also fixed in that file:
      `++ lib.optionals (config.programs.vicinae.enable
        or false) vicinae-addon`
      passed a **derivation** where `optionals` needs a list (and `++` a list) —
      the old file had `++ [vicinae-addon]`, restored. Zen now evaluates
      standalone with 4 extension drvs (`ublock-origin`, `dashlane`,
      `youtube-recommended-videos`, `vicinae-1.2.0`), so it can be added to
      `homeModules.maj` whenever you want. Open: delete the now-unused
      `rust-overlay` and `nurpkgs` inputs from `flake.nix`? That rewrites
      `flake.lock`, so left to you.
  - [x] `hardware.keyboard.zsa.enable` →
        `modules/hardware/peripherals/moonlander.nix` (+ `keymapp`, `wev`) —
        imported by the desktop host
  - [x] `location.provider = "geoclue2"`
  - [x] `security.pam` u2f `login.u2fAuth` / `sudo.u2fAuth` / `hyprlock.u2fAuth`
        — `peripherals/yubikey.nix` covers pcscd, gnupg agent,
        `programs.ssh.enableAskPassword`, the lock-on-removal udev rule and the
        yubikey packages, but none of the PAM wiring
  - [x] `nix.gc` (already partly in `core/nix.nix`)
  - [x] `users.defaultUserShell` — old was `pkgs.nushell`, new is `pkgs.bash` ✓
        (intentional switch, nushell is being dropped)
  - [x] imports of `/etc/nixos/hardware-configuration.nix` and
        `/etc/nixos/configuration.nix` → dropped; the per-host
        `modules/hosts/desktop/hardware-configuration.nix` replaced them
- [x] **Wire the orphan peripheral modules** — `moonlander`, `mxMaster4` and
      `yubikey` define `flake.nixosModules.*` that no host imports, so none of
      their settings reach the system. Add them to
      `modules/hosts/desktop/configuration.nix` (and later to laptop/work).
- [x] **`programs.nix`** (133 lines) → `modules/core/packages.nix` — the system
      package list:
      `vim wget git curl nixd openssl nettools killall zip unzip
      unrar vhs vlc ripgrep zenity sops whois exfat bitwig-studio reaper yabridge
      yabridgectl gcc brightnessctl catppuccin-papirus-folders phinger-cursors` +
      AI/other entries. Parts already have better homes: `nemo-with-extensions`
      → `modules/programs/nemo.nix`, `keymapp`/`wev` →
      `peripherals/moonlander.nix`, `solaar` → `peripherals/mxMaster4.nix`,
      `git`/`nano` → `core/base.nix`, `ffmpeg`/`wl-clipboard` → the desktop
      host. Also in this file: `nixpkgs.config` (`stdenv.cc.cc.lib`,
      `xorg.libX11`, `xorg.libICE`, `xorg.libSM`, `xorg.libXext`), `qt.enable`,
      `services.gnome.gvfs`, and `services.openssh.enable` — that last one is a
      **NixOS** option; it briefly lived in `homeModules.maj` and broke both
      profiles, and now sits in `core/base.nix` (consider whether every host
      should really run sshd).
- [x] **`display_manager.nix`** (41 lines) → **SDDM dropped**, replaced by
      `modules/desktop/login.nix` (`flake.nixosModules.login`, knobs under
      `my.login.*`) driving **greetd + noctalia-greeter 1.7.2**. The old module
      file is deleted and the host imports `login` instead of `sddm`. Why this
      one: - Wayland-native with **no extra compositor**: the package links
      `wlroots_0_20` itself and ships `noctalia-greeter-session`, so unlike
      `airlock` (which needs `cage`) there is no second layer and
      `services.xserver.enable` disappears — SDDM asserted xserver _or_ its own
      wayland support, and nixpkgs only knows how to launch weston/kwin there. -
      It is a **greeter only**; the Noctalia shell is an optional pairing, so
      not running the shell costs nothing. Its config splits along declarative
      lines: `greeter.toml` is the administrator file and is _never_ rewritten
      by the login UI or by sync (`docs/user/configuration.md:8`), while mutable
      state lives in `sync.toml`. nixpkgs installs the generated file there via
      a tmpfiles symlink and `settings` is a freeform TOML attrset. - Colours
      are addressed by **Material 3 role names** = Matugen's own vocabulary. The
      key list is authoritative in source: `requiredPaletteKeys()` at
      `src/greeter/appearance_sync.h:47` —
      `primary, on_primary, secondary, on_secondary, tertiary, on_tertiary,
        error, on_error, surface, on_surface, surface_variant,
        on_surface_variant, outline, shadow, hover, on_hover`
      (16; M3 has no hover role, so the template maps those two onto
      tertiary/on_tertiary). Ported / added: `QT_QPA_PLATFORM`,
      `services.accounts-daemon.enable`, the face-icon tmpfiles rule and
      `/etc/AccountsService/users/<user>` (users derived from
      `config.users.users` `isNormalUser`, so avatars work on any host), plus
      three things SDDM could not do: `[session].default = "niri"` (nixpkgs'
      niri module registers the session through
      `services.displayManager.sessionPackages`, so it is listed for free),
      `[keyboard]` XKB (`us` + `compose:ralt`, matching the session), and
      per-output `[output].{layout,scales,refresh_rate}` mirroring the desktop's
      DP-3/DP-4 geometry — set in the host file, since the greeter composites
      its own outputs and cannot read the home-side niri layout. Also:
      `security.pam.services.greetd.enableGnomeKeyring` (greetd owns the PAM
      conversation now and nixpkgs' niri module enables `gnome.gnome-keyring`,
      so without this the login vault stays locked), `u2f.enable` ←
      `my.login.u2f` (default off), `hardware.graphics.enable` mkDefault for
      EGL, and `environment.systemPackages = [cursor.package]` because nixpkgs
      only points the greeter at `<pkg>/share/icons` without installing it.
      Verified against the evaluated host: greetd command is
      `…-noctalia-greeter-1.7.2/bin/noctalia-greeter-session`,
      `passwordlessSyncUsers = ["maj"]`, cursor block
      `{theme="phinger-cursors-light"; size=24; path="…/share/icons"}`, output
      block
      `{layout="DP-3:0,0; DP-4:440,1440"; scales="DP-3:1; DP-4:1";
      refresh_rate="DP-3:144; DP-4:60"}`,
      tmpfiles icon rule + `/etc/AccountsService/users/maj` present, toplevel
      builds. Key names had to be fixed twice: nixpkgs hands `settings` straight
      to `pkgs.formats.toml`, so the camelCase option names leaked as
      `themeMode`/`cornerRadiusScale`/ `fillMode`, all three of which the
      greeter would silently ignore — the file now emits
      `theme_mode`/`corner_radius_scale`/`font_family`/`fill_mode`. **Matugen
      wiring** (home side): `modules/theming/login-greeter.nix`
      (`flake.homeModules.login-greeter`, imported from `theming.nix`, `enable`
      defaults to `theme.matugen.enable`) registers
      `modules/templates/noctalia-greeter.toml` — a _palette fragment only_,
      because a complete `[appearance.palette]` in `greeter.toml` would override
      sync forever (`configuration.md:35`) — plus a `post_hook` running
      `login-greeter-sync`, which stages
      `$XDG_RUNTIME_DIR/noctalia-greeter-sync/` with `sync.toml` (+
      `wallpaper.<ext>`) and calls
      `pkexec noctalia-greeter-apply-appearance --sync <staging>`. Staging rules
      come from `src/tools/secure_appearance_sync.cpp`: path must be exactly
      `/run/user/<uid>/noctalia-greeter-sync`, caller uid from `PKEXEC_UID` (or
      `SUDO_UID`), `sync.toml` <= 256 KiB, wallpapers <= 256 MiB named
      `wallpaper.<ext>` / `wallpaper-<connector>.<ext>`, `appearance.scheme`
      must be `"Synced"`, `theme_mode` must be `light|dark`, the palette must be
      complete, and every `[appearance.wallpaper].path` must be
      `/var/lib/noctalia-greeter/<staged name>` — the helper copies the staged
      file there itself, which is why no group membership or writable `/var/lib`
      hack is needed: the polkit rule from `passwordlessSyncUsers` is the entire
      privilege story. Tested: the template renders all 16 roles via real
      matugen 4.2.0; the staged file round-trips through `builtins.fromTOML`
      with the right mode/scheme/path;
      `…-apply-appearance --supports secure-sync-v1` succeeds on 1.7.2 (so the
      passwordless path exists); and the script's failure path behaves — on this
      not-yet-switched system `pkexec` answered "Not authorized", the script
      warned, exited 0 and removed the staging dir, so a refused sync cannot
      break the wallpaper daemon. Two bugs surfaced by building it:
      `apply-colors` had no `--prefer`, and matugen aborts on any image with
      several dominant colours when no terminal is attached ("Multiple source
      colors found, no preference was inputted, and a terminal was not
      detected") — that is _every_ daemon-triggered run, so the pipeline was
      silently broken end to end; now `--prefer=saturation`. And matugen invokes
      `post_hook` with **no arguments at all** (verified: `$*` empty,
      environment inherited), which is why `apply-colors` exports
      `APPLY_COLORS_IMAGE`/`APPLY_COLORS_MODE` for hooks that need the source. ⚠
      Consequences: skwd's `lockScreens.sddmImage` support is now dead config
      (no SDDM theme to patch), and the login palette only updates after the
      first wallpaper change once the new system is running — or by invoking
      `login-greeter-sync` by hand. `networking.hostName` actually moved (now
      per host ✓). The battleye `networking.extraHosts` entries
      (`0.0.0.0 paradise-s1/test-s1/paradiseenhanced-s1.battleye.com`) and the
      firewall rules for 42420, 7777 and the 1714-1764 / 27015-27030 ranges are
      still _only_ in `config/shared/network.nix` — if that was ticked
      deliberately (rules dropped) fine, otherwise `core/networking.nix` still
      needs them.
- [x] **`yubikey.nix`** (29 lines) → `modules/hardware/peripherals/yubikey.nix`
      — `services.pcscd.enable`, `services.udev.extraRules` locking the session
      on removal, `programs.gnupg.agent` (+ SSH support),
      `programs.ssh.enableAskPassword`, packages
      `yubioath-flutter yubikey-manager pcsc-tools`. Imported by the desktop
      host; the PAM u2f bits lived in `config/shared/default.nix`, not here (see
      above).
- [x] **`logitech.nix`** (6 lines) →
      `modules/hardware/peripherals/mxMaster4.nix` —
      `hardware.logitech.wireless.enable` + the `solaar` package. Deviation:
      `services.solaar.enable` is _not_ used; solaar is started by niri
      `spawn-at-startup = ["solaar" "-w" "hide"]` instead. Imported by the
      desktop host.
- [x] **`usb.nix`** (3 lines) → `modules/services/udisks2.nix`
      (`services.udisks2.enable`), imported by the desktop host.
- [x] **`shell.nix`** (4 lines) — `environment.shells = [ nushell ]`,
      `programs.fish.enable`. Nothing to do: fish is unwanted and nushell is
      dropped, and `core/base.nix` already sets
      `users.defaultUserShell = pkgs.bash` (NixOS adds the user's shell to
      `/etc/shells` on its own, so no `environment.shells` entry is needed for
      bash). Delete the old file.
- [x] **`ssh.nix`** (2 lines) — empty, delete.
- [x] **`hyprland.nix`** (29 lines) — xdg portals for hyprland; only port if the
      hyprland home module comes back, otherwise delete.
- [x] **`patches/xpad-unofficial-receiver.patch`** — used by the desktop kernel
      patch; move out of `config/` (e.g. `pkgs/patches/`) since `config/` is
      going away.

## 6. NixOS: desktop host leftovers (`config/desktop/default.nix`, 163 lines)

- [ ] `services.skwd-deck` (steamcmd `extraPackages`) → the upstream input
      already provides `skwd-wall.nixosModules.skwd-deck` (options
      `enable`/`extraPackages`/`modelPackage`/`drawingModelPackage`, and it
      declares the `skwd-walld` user service), but nothing enables it —
      `theming/skwd-wall.nix` only pulls in the packages. Importing that module
      would also duplicate the `skwd-walld` unit defined in
      `theming/skwd-wall.nix`, so pick one owner.
- [x] `boot.kernelPackages = pkgs.linuxPackages_latest` — set in
      `modules/hosts/desktop/configuration.nix`; uinput + the
      **xpad-unofficial-wireless-receiver kernel patch** are in
      `modules/hardware/peripherals/xbox360receiver.nix` (`boot.kernelModules`,
      `boot.kernelPatches` pointing at `pkgs/patches/…`,
      `hardware.uinput.enable`), imported by the host. Correction to the earlier
      note here: the old `config/desktop/default.nix` never had
      `boot.extraModprobeConfig` — nothing to port.
- [x] `services.wivrn` (+ VAAPI h265 config) → `modules/services/wivrn.nix` -
      dropped
- [x] OBS virtual camera (`programs.obs-studio` config incl. `v4l2loopback`) →
      `modules/services/obs.nix` - Dropped
- [x] `programs.steam` bits not in `gaming.nix`: `gamescope`, `protonup-qt`,
      `gpu-viewer`, `vulkan-tools`, `wine`, `winetricks`, `dotnet-runtime`,
      `powershell`, `android-tools`, `lm_sensors`, `fluffychat`,
      `element-desktop`, `sniffnet` + `security.wrappers.sniffnet`,
      `inputs.hytale` launcher, `osu-lazer-bin`, `clonehero`, `vintagestory`
      system user/group (`mangohud`, `gamemode`, `steam-hardware`, the DualSense
      udev rule and `blueman` are already covered by `gaming.nix` /
      `bluetooth.nix`)
- [x] `users.users.maj.extraGroups` += `adbusers audio gamemode` (currently only
      `networkmanager wheel` in `nixosModules.maj`)
- [x] `services.blueman.enable` → `modules/hardware/bluetooth.nix`, imported by
      the desktop host
- [x] `udev.extraRules` for the PS5 DualSense touchpad — already in
      `modules/gaming/gaming.nix` ✓, verify nothing was lost

- [x] **Games were missing from the system build** (found while auditing, fixed):
      the game modules had been moved out of `homeModules.maj` into the standalone
      `homeConfigurations.maj` list only, so `nixos-rebuild` produced a session with
      no Steam/MangoHud/gamescope. Now:
  - `modules/gaming/games.nix` declares `flake.homeModules.games`, an aggregate of
    the session-side gaming modules (`gaming`, `star-citizen`, `minecraft`,
    `hytale`, `clone-hero`, `osu-lazer`). System-side gaming stays in
    `nixosModules.gaming`, so "is this a gaming machine" is two host-level choices.
  - The host file binds `profileModules = with self.homeModules; [desktop games]`
    once and feeds that same list to **both** `home-manager.users.maj.imports` and
    `homeConfigurations.maj`, which is what makes the two profiles unable to drift
    again. This also answers the NOTE above about the dual-profile duplication: the
    duplication is gone even though both entry points remain.
  - Also fixed while in there: `hardware = { hardware.opentabletdriver.enable; }`
    in the host made the path `hardware.hardware.opentabletdriver`, an undeclared
    option, and **broke the toplevel eval**; it now lives in `nixosModules.gaming`.
    Verified: `config.hardware.opentabletdriver.enable = true`, 11 game packages in
    the attached profile, both derivations build.
## 7. NixOS: laptop + work hosts (nothing exists yet)

- [x] `modules/hosts/laptop/configuration.nix` + `hardware-configuration.nix` +
      `flake.nixosConfigurations.laptop` — from `config/laptop/default.nix` (20
      lines): blueman, `linuxPackages_latest` with the uinput + xpad patch,
      clonehero - Laptop will be ported later
- [x] `modules/hosts/work/configuration.nix` + `hardware-configuration.nix` +
      `flake.nixosConfigurations.work` — from `config/work/default.nix` (67
      lines): `virtualisation.docker`, `users.groups` docker/audio,
      `services.postgresql` + `beekeeper-studio` + `openvpn`, python set,
      bluetooth, 32-bit graphics, `services.bolt`, `services.xserver` amdgpu +
      `updateDbusEnvironment`, tailscale, `programs.steam`,
      `networking.wireguard.wg0-backup` - Work profile dropped for now
- [x] `config/work/pg_user.nix` (24 lines) → work-host module - Work profile
      dropped
- [x] per-host home wiring: `homeModules.desktop` / `homeModules.work` (§4) into
      the matching host / `homeConfigurations`

---

## Structural issues

- [ ] **Two writers for the lock screens.** skwd's `lockScreens.*` key set
      (`image`, `swaylock`, `hyprlock`, `dms`, `noctalia`, `sddmImage`) rewrites
      those configs at runtime — including the swaylock image that
      `modules/programs/swaylock.nix` sets from `theme.lockscreen.wallpaper`.
      Decide per target whether Nix or skwd owns it (skwd also refuses to touch
      a file it does not own: "SDDM image changed outside Skwd", "read-only").
      With SDDM replaced by `modules/desktop/login.nix`, `sddmImage` and
      `hyprlock` are now dead targets, and `lockScreens.noctalia` is harmless:
      it writes the **shell's** `settings.toml`, not the greeter's
      `/var/lib/noctalia-greeter/sync.toml`, so it cannot fight
      `login-greeter-sync`. Only `lockScreens.swaylock` still collides, with
      `programs.swaylock.settings.image`.
- [ ] **skwd has a day/night vocabulary already** (`schedule.*`,
      `theme.mode = follow`, `SKWD_FAKE_TIME`, `dayTime`/`nightTime`/`dayMode`/
      `nightMode` in the binary) — relevant to the `colorScheme = "auto"` path:
      if skwd is the authority, it is the one resolving auto, and `apply-colors`
      receives `day`/`night` via `%mode%`.
- [x] **`programs.niri.settings` does not exist — the niri flake input was
      dropped.** Resolved: the monitor block moved to
      `flake.homeModules.desktop` (`wayland.windowManager.niri.settings`, host
      file `modules/hosts/desktop/configuration.nix`). Notes for the record:
      nixpkgs 27.05's `programs.niri` module
      (`nixos/modules/programs/wayland/niri.nix`) only has `enable`, `package`
      and `useNautilus`; it _does_ add `services.displayManager.sessionPackages`
      and `services.displayManager.defaultSession = mkDefault "niri"` (so SDDM
      lists niri for free). Re-adding `inputs.niri.nixosModules.niri` for a
      system-wide `settings` would give two writers for
      `~/.config/niri/config.kdl`.
- [x] **No `nixpkgs.overlays` module** — resolved: there is deliberately **no**
      global overlay module. `rust-overlay`, `nurpkgs` and the dxvk override
      were dead (nothing referenced them), `nix-citizen` is used via
      `inputs.nix-citizen.packages`, and `firefox-addons` is scoped inside
      `modules/programs/zen-browser.nix` with a private `import inputs.nixpkgs`
      (see §5). Remaining question: delete the unused `rust-overlay` / `nurpkgs`
      inputs (`flake.nix:51` and `:57`) — needs a `flake.lock` rewrite, so
      untouched for now.
- [x] **`modules/services/ollama.nix` is a `flake.homeModules`** but
      `services.ollama` is a NixOS option — resolved: it is now
      `flake.nixosModules.ollama`, imported from `nixosModules.maj`.
      `package =
      lib.mkDefault pkgs.ollama-rocm` so a non-ROCm host can
      still override it.
- [ ] **Three flake-module declaration styles coexist**
      (`flake.homeModules.x =`, `flake = { nixosModules.x; homeModules.x; }`,
      `flake.nixosModules.x =`) — normalise when convenient; greps for one style
      miss the others.
- [x] **`utilities.nix` + `sysOptions`/`wallpapers` are dead.** Deleted with
      `git rm utilities.nix`; nothing referenced it after `config/`+`home/` went.
      The replacements that were used across the port: `sysOptions.user` →
      `config.home.username`, `sysOptions.theme` → `theme.colorScheme` / Matugen,
      `sysOptions.name` → `networking.hostName` (the `nrb` alias derives the flake
      attribute from `hostname` at runtime instead), `wallpapers` →
      `${self}/media/wallpaper`, `sysOptions.cursorSize`/`wallpaper` → per-module
      knobs (`my.login.cursor.size`, `theme.lockscreen.wallpaper`), and the
      `mkSystem` overlay list → a scoped `addonPkgs` set in `programs/zen-browser.nix`
      (see §5).
- [ ] **`media/` paths**: `modules/users/maj.nix` uses `../../media/...`
      (works); `theme.lockscreen.wallpaper` in `modules/programs/swaylock.nix`
      defaults to `"${../../media/wallpaper}/3440x1440.png"` — if media ever
      moves, update both.
- [ ] **import-tree constraint**: any non-module `.nix` file inside `modules/`
      gets evaluated as a flake module. Keep helpers in `pkgs/` (precedent:
      `pkgs/obsidian-plugins/`) or extend the filter in `flake.nix` (currently a
      single `filterNot (hasInfix "hardware-configuration")` predicate).
      Non-`.nix` files (e.g. `modules/templates/starship.toml`) are safe.
- [ ] **the flake evaluates the _git tree_, not the working directory** — two
      failure modes that cost real time: an **untracked** module is invisible to
      `self.homeModules`/`self.nixosModules` (`undefined variable <name>` at the
      import site — run `git add` first, not `nix eval`), and a tracked but
      **empty** `.nix` under `modules/` breaks the whole flake with
      `syntax error, unexpected end of file`.
- [x] **`programs.nix-ld.libraries` had lost 15 entries in the port — restored.**
      Assigning that option is a total redefinition (nixpkgs default is `[ ]`,
      `nixos/modules/programs/nix-ld.nix:30`), so `core/nix-ld.nix` silently dropped
      the X/GTK/font stack the old `config/shared/programs.nix` carried. It is now the
      union, with the three names nixpkgs moved out of the `xorg` set modernised
      (`xorg.libICE`→`libice`, `libSM`→`libsm`, `libXext`→`libxext` — they emitted
      deprecation warnings). Verified against the evaluated host: the option resolves
      to 40 entries (ours plus what other modules add, e.g. steam), including `glib
      cairo pango harfbuzz fontconfig freetype libxcb libxcb-util libxcb-keysyms
      libice libsm libxext expat curl zstd`, and the xorg warnings are gone.
- [ ] **No system-side fonts.** `config/shared/fonts.nix` set
      `fonts.packages = [twitter-color-emoji joypixels google-fonts
      nerd-fonts.sauce-code-pro]` plus `fonts.fontconfig.defaultFonts`; the new tree
      only has the home-side `theming/fonts.nix` and `login.nix`'s single
      `fonts.packages = [inter]`. Consequence: emoji/nerd glyphs are missing for the
      greeter, for root and for any user before their home profile activates.
      (`nixpkgs.config.joypixels.acceptLicense` did move, to `nixosModules.maj`.)
- [x] **Delete `config/`, `home/`, `utilities.nix`.** Done. Because the flake
      evaluates the git tree, this is what turns every "still not ported" note in
      §5/§6 into a deliberate omission — and what makes `git show f82ab84:config/...`
      the only way to read the old text any more.

## Content lost by deleting the old tree

Not bugs — this is what was still only in `config/`/`home/` when they were removed.
Each line is restorable verbatim with e.g.
`git show f82ab84:config/shared/network.nix`.

- [ ] **Star Citizen / game networking firewall rules** — `allowedTCPPorts`
      `42420`, `7777`; `allowedUDPPortRanges` `1714-1764`, `27015-27030`; and the
      battleye `networking.extraHosts` sinkholes (`paradise-s1`,
      `paradise-test-s1`, `paradiseenhanced-s1.battleye.com` → `0.0.0.0`). Only ever
      lived in `config/shared/network.nix`, so remote play and RSI's connectivity
      requirements now have no rules. → `modules/core/networking.nix`.
- [ ] **System-side fonts** (`config/shared/fonts.nix`): `fonts.packages =
      [twitter-color-emoji joypixels google-fonts nerd-fonts.sauce-code-pro]` and
      `fonts.fontconfig.defaultFonts`. See the open item above — the greeter and root
      still have no emoji/Nerd glyphs.
- [ ] **`DISCORD_SKIP_HOST_GPU_BLOCKLIST`** from the old
      `config/shared/default.nix` `environment.variables` block (the rest of that
      block is ported into `modules/users/maj.nix`).
- [ ] **System package list** (`config/shared/programs.nix`
      `environment.systemPackages`) — the essentials moved into
      `modules/users/maj.home.packages`, these never did and are now simply absent:
      `wget nixd killall zip unrar zenity sops exfat yabridge yabridgectl
      easyeffects scc ncspot webkitgtk_6_0 claude-code codex gpu-viewer
      vulkan-tools lm_sensors fluffychat element-desktop sniffnet` (and its
      `security.wrappers` capability), plus the `vintagestory` system user/group.
      `wine`/`winetricks` came back in `modules/gaming/gaming.nix`.
- [ ] **`nixpkgs.config.permittedInsecurePackages`** (`beekeeper-studio-5.5.3`,
      `dotnet-runtime-8.0.23`, `libsoup-2.74.3`, `libxml2-2.13.8`) — harmless while
      nothing depends on them, but re-adding `dotnet-runtime` will fail with an
      insecure-package assertion instead of a missing attribute. → belongs in
      `core/nix.nix` next to `allowUnfree`.
- [ ] **`qt.enable` / `services.gnome.gvfs`** system-side: Qt theming is now
      home-side (`theming/qt.nix`), and gvfs arrives only through the home `swaync`
      module, so a host that skips swaync loses the mpris/portal backend.
- [ ] **Dropped by decision, listed for completeness:** wivrn, OBS virtual camera +
      v4l2loopback, skwd-deck steam extras, hyprland/waybar/alacritty/rio/fish/
      walker/chrome/yabridge, kdeconnect/rofi/quickshell, nushell (replaced by the
      bash stack), and the whole laptop/work host config.

## MATUGEN MISSING (colour debt)

Catppuccin is deprecated in favour of Matugen; these are the explicit TODO
markers:

| file                            | line   | what                                                                                |
| ------------------------------- | ------ | ----------------------------------------------------------------------------------- |
| `modules/programs/obsidian.nix` | 31, 35 | `cssTheme = "Catppuccin"`, `accentColor = "#fab387"`                                 |
| `modules/programs/octotype.nix` | 12     | Catppuccin hexes in the generated `octotype/config.toml`                             |
| `modules/programs/swaync.nix`   | —      | written colour-free, no marker; needs a `style.css` template                         |

Filled since this table was written: `zed`, `yazi` and `neovim` register
upstream templates (neovim additionally wires a SIGUSR1 hot-reload entry, and
nvf's native `vim.theme.name = "base16"` installs RRethy/base16-nvim), while
`starship`, `fzf` and the ble.sh faces use the reserved kitty slots 232-255
directly — Matugen then reaches them through the terminal palette, which also
repaints shells that are already open.

Registered templates (13): `btop`, `gtk3`, `gtk4`, `kitty`, `login-greeter`,
`millennium`, `neovim`, `niri`, `qt5ct`, `qt6ct`, `spicetify`, `yazi`, `zed`.
Three colour-debt markers remain in the code (obsidian ×2, octotype), plus
swaync which has no marker and needs an authored template. **Ask before adding
new templates.**

Useful: `inputs.matugen-themes/templates` already contains candidates for the
debt above — `nvim-colors.vim`, `zed-colors.json`, `obsidian.css`,
`yazi-theme.toml`, `rofi-colors.rasi`, `alacritty.toml`, `helix.toml`,
`kvantum-colors.kvconfig`, `mako`, `tmux-colors.toml`, `wezterm_theme.toml`,
`fuzzel.ini`, `firefox-colors.css`, `quickshell.json` — so most of these need
only a registration, not a new template. There is **no** upstream swaync or
octotype template; those would be authored from scratch.

## Blocked upstream: skwd cannot delegate colours (workaround in place)

**Feature request for liixini/skwd-wall** (tested on `1.0.0-beta.29`,
input rev `3f80b1922aa6674065970dc6b78fc948960e84d5`).

Goal: skwd stays the wallpaper authority, but an *external* colour pipeline owns
the generated app files. Colours are declarative in Nix
(`theme.matugen.templates.*` -> `~/.config/matugen/config.toml`), so the daemon
has to invoke our script instead of rendering its own vendored template set.

skwd parses and even accepts the relevant settings through
`skwd-helm import`, but never acts on any of them:

| setting | result |
| --- | --- |
| `matugen.command` | accepted; used only as the **path to the matugen binary**, not as an overridable command |
| `matugen.externalCommand` | accepted by import, **ignored at runtime** |
| `externalMatugenCommand` (top level) | present in `config.json` as `null`; rejected as a look key, ignored when written directly |
| `theme.authority = "external"` | accepted by import, changes nothing |
| `theme.targets` / `theme.apps` / `integrations.*` | not look keys at all (import applies 0), only reachable from the GUI |

Evidence — `journalctl --user -u skwd-walld` after every wallpaper change:

```
theme apply: backend=matugen mode=dark src=.../wallhaven-rqwjr1.jpg
matugen ok for .../wallhaven-rqwjr1.jpg (--source-color-index 0)
```

`--source-color-index` is skwd's own built-in command template

```
matugen -c %config% image %path% -t %scheme% -m %mode% --source-color-index %index%
```

and the `%config%` it passes is `~/.cache/skwd-wall-v2/matugen/config.toml`,
whose `[templates]` section is empty:

```toml
[config]
reload_apps = false

[templates]
```

So matugen runs with no templates and only rewrites skwd's private palette
(`~/.cache/skwd-wall-v2/colors.json`, 209 B). None of the Nix-registered
templates (kitty, gtk3/4, qt5ct/6ct, btop, spicetify, starship, login-greeter)
are ever rendered from `~/.config/matugen/config.toml`.

Requested behaviour: when `theme.engine = matugen`, honour an external colour
command (or an external matugen config / template directory) so an outside
source of truth can own the generated files instead of the vendored templates
in `~/.config/skwd-wall-v2/matugen/templates/`.

**Workaround (option A, implemented).** skwd *does* rewrite its palette file on
every change, so `modules/theming/skwd-wall.nix` installs
`systemd.user.paths.skwd-retheme` watching that file and triggering
`skwd-retheme.service`, which resolves the current wallpaper
(`skwd-helm current --json`, falling back to `last-applied.json`) and runs
`apply-colors`. Fully declarative, no daemon cooperation needed; the cost is one
extra matugen run per change. Remove the two units if upstream adds the hook.

Verified live: a wallpaper change regenerates `kitty/colors.conf`,
`btop/themes/matugen.theme`, `gtk-3.0/colors.css` and the greeter palette, and
the greeter sync reports `installed appearance into '/var/lib/noctalia-greeter'`.

### Open colour issues (separate from the above)

- **niri has no colour producer.** No niri template is registered, so its
  colours come from `theme.*` at eval time and never change at runtime. niri
  26.04 *does* support `include` (verified with `niri validate`), and upstream
  matugen-themes ships `niri-colors.kdl`, so the fix is a registered template
  writing `~/.config/niri/colors.kdl` plus an `include` in `config.kdl`.
  Needs approval (new template).
- **kitty does not hot-reload.** `include colors.conf` is read at startup, so an
  already-running window needs Ctrl+Shift+F5 after a regeneration.
- **spicetify + matugen is not working** and is deliberately left alone for now
  (`spicetify apply` reports "Could not detect Spotify location";
  `config-xpui.ini` is not managed by home-manager, so `spotify_path` is empty).
  `modules/programs/spotify.nix` keeps its `post_hook` as-is.

## Deliberately not ported (commented out in `home/shared/default.nix`)

`chrome` (25), `fish` (65), `hyprland` (392), `rio` (104), `walker` (14),
`waybar` (278), `yabridge` (12) — plus `alacritty` (71), which is not even
imported, and `kdeconnect` (6), `rofi` (21), `quickshell` (7 + the 17-file
`home/shared/quickshell/` QML tree), which are simply unused. Decide
delete-or-keep; they are the bulk of the old-tree line count and none of them
are reachable from the flake.

## Verification

```sh
# syntax
find modules pkgs -name '*.nix' -exec nix-instantiate --parse {} \; >/dev/null

# flake + both configurations
nix flake metadata >/dev/null && echo flake-ok
nix eval --raw .#homeConfigurations.maj.config.home.username        # → maj
nix eval --raw .#nixosConfigurations.desktop.config.networking.hostName # → maj-desktop

# full build (the real test) — this level is what surfaces option-type errors
# that `nix-instantiate --parse` and plain eval miss (e.g. lib.mkDefault inside
# an attrsOf (oneOf [str int float bool]) option)
nix build .#homeConfigurations.maj.activationPackage --no-link
nix build .#nixosConfigurations.desktop.config.system.build.toplevel --no-link

# inspect generated files
nix eval --raw '.#homeConfigurations.maj.config.xdg.configFile."matugen/config.toml".source'
nix eval --raw '.#homeConfigurations.maj.config.programs.bash.initExtra'

# check the derivations resolve without building everything
nix eval --raw .#homeConfigurations.maj.activationPackage.drvPath
nix eval --raw .#nixosConfigurations.desktop.config.system.build.toplevel.drvPath

# realise a readOnly helper that is not a flake output (apply-colors, the skwd
# look pack, the per-transition packs, skwd-random-wallpaper):
nix-instantiate --impure -E 'let c = (builtins.getFlake
  "git+file:///home/maj/nixconf").homeConfigurations.maj.config;
  in c.theme.skwd-wall.lookPack'
nix build --no-link --print-out-paths '<the .drv printed above>^out'

# probe skwd config writes without touching the daemon
skwd-helm import <pack> --merge --dry-run

# evaluate a broken host without editing it: alongside the host module, pass a
# module that declares the missing option and/or an overlay faking a removed
# package (see the `stub`/`fake` blocks in /tmp/sddm-host.nix, written 2026-12-13)
```

Note: `nix fmt` is unavailable (no nixfmt in PATH) — format by hand. `python3`
is absent, so use `sed`/`awk`/`od`/`cat -A` or `nix-instantiate` for byte-level
work. Beware when hand-retyping configs: private-use-area glyphs (Nerd Font /
powerline symbols in starship, swaync, btop) are invisible in terminal output
and get silently dropped — copy bytes from the old file instead.

### Module-writing gotchas (learned the expensive way)

- Matugen `post_hook`s run in the **systemd user service's** PATH — which is only
  jq/coreutils/skwd/apply-colors plus `/run/wrappers/bin`. There is no procps and
  not even the home-manager profile `bin` there, so every command in a hook must
  be an absolute path (`lib.getExe' pkgs.procps "pkill"`). A bare `pgrep` guard is
  silently false and the hook becomes a no-op — which is exactly why the neovim
  reload appeared to do nothing.
- nvf's wrapper execs the editor as `.nvim-wrapped`, so `pkill -x nvim` only
  reaches mnw's `--embed` helper and never the instance holding the autocmd.
  Signal both names.
- `nvim_set_hl` **replaces** the whole highlight group and accepts no `inherit`
  key (that belongs to `nvim_get_hl`). Writing `{ bg = "NONE" }` to get
  transparency therefore also erases the foreground; read the group back with
  `nvim_get_hl`, set `bg = "NONE"` on the table and write it again.
- Per-host home config belongs to the **host file**, never to a user module:
  `flake.homeModules.<host>` is declared in
  `modules/hosts/<host>/configuration.nix` and attached there with
  `home-manager.users.maj.imports =
  [ self.homeModules.desktop ];` (`imports`
  is a list option, so it appends to what `nixosModules.maj` sets), and the
  standalone `flake.homeConfigurations.<user>` — which pins the system,
  `home.stateVersion` and the host module — lives in that host file too. Putting
  either in `modules/users/maj.nix` leaks the desktop monitor layout and
  host-only packages onto every other host that adds maj.
- `nixpkgs.config` inside a shared home module breaks the NixOS path when
  `home-manager.useGlobalPkgs = true`; put it in the standalone config only.
- A module that mixes top-level `config`/`options` with plain sibling attrs
  (`environment.systemPackages = [...]` next to `options.foo`) fails with "has
  an unsupported attribute `environment`" — keep everything inside `config`.
- Home modules must never read `osConfig.*`: the standalone
  `flake.homeConfigurations.maj` is built with `osConfig = null`, so anything
  inherited from `osConfig.system.stateVersion` breaks that path. Set such
  values at the call site instead.
- `home-manager.users.<name>` takes **one** module value (its type is
  `attrsOf (submoduleWith …)`), so a list fails, and you cannot assign the
  module and a dotted sub-option of it separately in the same block. The working
  form (see `nixosModules.maj`) folds both into one attrset:

  ```nix
  home-manager.users.maj = {
    imports = [self.homeModules.maj];
    home.stateVersion = config.system.stateVersion;
  };
  ```
- Options whose type is a flat attrset of scalars (`programs.kitty.settings`,
  `programs.btop.settings`) reject `lib.mkDefault` values, and their keys are
  the literal app directives (`font_size`, `font_family`), not invented names.
- Inside `''`-strings, bash's `''` empty literal does not round-trip (`''''`
  produced `'''`); and a nested `${…}` inside an antiquotation is a parse error
  — hoist such lists into the `let`.
- NixOS-only options must not appear in home modules:
  `fonts.fontconfig.useEmbeddedBitmaps` and `services.ollama` both bit us. Grep
  the nixpkgs source in `/nix/store` to check.
- Hand-copied files carry typos that parse fine, all of these actually happened
  (wrong → right): `security.rtkit.eanble` → `enable`, `home.uername` →
  `username`, `home.stateversion` → `stateVersion`, `enable32bit` →
  `enable32Bit`, `liba-vdpau-driver` → `libva-vdpau-driver`,
  `xwayland-sattelite` → `xwayland-satellite`, `obisidian` → `obsidian`,
  `theme.matguen.applyColors` → `theme.matugen.applyColors`, and `fontSizes.nix`
  declaring `flake.homeModules.fonts`. Re-read every port against its source —
  `--parse` cannot see any of them.
- **Matugen `post_hook` is executed as `$SHELL -c '<hook>'`.** Verified with
  matugen 4.2.0: writing `post_hook = "foo.sh || true"` produced a _nushell_
  parser error (`The '||' operator is not supported in Nushell`) because the
  running system's `$SHELL` is still nushell — the hook inherits the user's
  login shell, so shell syntax in it is not portable across the nushell→bash
  migration. Register bare executable paths and handle failure inside the
  script. Also verified: matugen ignores hook failures entirely (exit code
  stayed 0 when the hook was unparseable), so a `post_hook` can never abort
  palette generation.
- **Greeter config keys are snake_case, and nixpkgs passes `settings` straight
  to `pkgs.formats.toml`.** Nix-side option names must not leak: `themeMode`,
  `cornerRadiusScale` and `fillMode` all evaluated fine, built fine and would
  have been silently ignored by the greeter. Same class of bug as
  `programs.kitty.settings`, where the literal directive names matter.
- **Reading any single value under `config.` forces the whole module merge**, so
  an undeclared option anywhere in the imports breaks the eval even when the
  attribute you asked for is unrelated — that is how `services.openssh` inside
  `homeModules.maj` surfaced while evaluating `config.home.username`. Cheapest
  check for a new module is therefore
  `nix eval --raw .#nixosConfigurations.desktop.config.networking.hostName` (or
  `...homeConfigurations.maj.config.home.username`); `nix-instantiate --parse`
  and `nix flake metadata` cannot see option errors at all.
