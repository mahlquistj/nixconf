{ inputs, ... }:
{
  flake.homeModules.discord =
    { config, lib, pkgs, ... }:
    let
      cfg = config.my.discord-phoenix;

      # Mirrors nixcord's own default (modules/options/discord.nix). Verified to
      # evaluate to the same .drv as the installed package, so opting in adds one
      # ~7 KB derivation instead of re-downloading or rebuilding the client.
      base = pkgs.callPackage "${inputs.nixcord}/pkgs/discord/phoenix" {
        sunbird = null;
      };

      # Re-wrap nixcord's launcher with extra environment. `override` has to be
      # forwarded: nixcord calls `phoenix.package.override { sunbird, withPatches,
      # commandLineArgs }` when those options are set
      # (modules/lib/packages/packages.nix:82) and decides whether that is legal by
      # inspecting the formal argument names of `override`
      # (modules/lib/discord.nix:13). Without matching formals it throws rather than
      # silently ignoring them.
      wrap = pkg: env: pkgs.symlinkJoin {
        name = "${pkg.pname}-${pkg.version}-wrapped";
        paths = [ pkg ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram "$out/bin/${pkg.pname}" ${
            lib.escapeShellArgs (
              lib.flatten (lib.mapAttrsToList (name: value: [ "--set" name value ]) env)
            )
          }
        '';
        meta = pkg.meta;
        passthru = pkg.passthru // {
          override =
            {
              sunbird ? null,
              channel ? null,
              withPatches ? false,
              useFHSEnv ? false,
              commandLineArgs ? [ ],
            }@args:
            wrap (pkg.override args) env;
        };
      };
    in
    {
      imports = [ inputs.nixcord.homeModules.nixcord ];

      options.my.discord-phoenix.disableRadvVulkanVideo = lib.mkEnableOption ''
        hiding Mesa's Vulkan Video extensions from Discord Phoenix with
        RADV_DEBUG=novideo.

        RADV's Vulkan Video encoder blocks on Vulkan queue fences (a
        `vk-video-wait` thread) while the GPU is loaded, so Phoenix misses encoder
        deadlines: viewers see stutter while the local desktop stays fine. Without
        those extensions Phoenix encodes the same AV1 on the same VCN hardware
        through Mesa's VA-API path instead. Only meaningful on AMD; leave this off
        elsewhere.
      '';

      config.programs.nixcord = {
        enable = true;

        # Legacy Discord is off in favour of the Phoenix client
        discord = {
          enable = false;
          phoenix = {
            enable = true;

            # Off by default: without the option this stays nixcord's own package.
            package =
              lib.mkIf cfg.disableRadvVulkanVideo (
                wrap base {
                  RADV_DEBUG = "novideo";
                }
              );
          };
        };
      };
    };
}
