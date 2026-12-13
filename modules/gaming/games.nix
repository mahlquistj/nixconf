{
  self,
  ...
}: {
  # Everything gaming-related that belongs in a *user session*, aggregated so a
  # host can opt into the whole role with one name. Split by half on purpose:
  #
  #   - `nixosModules.gaming`   system side: steam, gamemode, udev rules,
  #                             steam-hardware, opentabletdriver
  #   - `flake.homeModules.games` session side: this list
  #
  # A host that is not a gaming machine (work, a future laptop) leaves `games` out
  # of its profile module list and out of its nixosModules imports; nothing else
  # has to change. `modules/gaming/gaming.nix` carries a TODO about turning this
  # into a real capability option — a plain per-host list is cheaper to read while
  # there are only three hosts.
  flake.homeModules.games = {
    imports = with self.homeModules; [
      gaming # mangohud, lutris, heroic, protonup-qt, gamescope
      star-citizen # rsi-launcher
      minecraft # prismlauncher
      hytale
      clone-hero
      osu-lazer
    ];
  };
}
