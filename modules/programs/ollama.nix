{
  self,
  inputs,
  ...
}: {
  flake.homeModules.ollama = {
    config,
    lib,
    pkgs,
    ...
  }: let
    # ROCm build so the 9070 XT is used; swap for pkgs.ollama-vulkan or
    # pkgs.ollama-cpu on a host without ROCm.
    package = pkgs.ollama-rocm;
  in {
    # Ollama runs as a systemd *user* service, which is what lets the daemon use
    # the model store that already exists: ~/.ollama/models (21G), ollama's own
    # default location relative to HOME.
    #
    # nixpkgs' services.ollama cannot point at a home directory:
    #   - serviceConfig.ProtectHome = true makes /home invisible to the unit;
    #   - without services.ollama.user it runs as an ephemeral DynamicUser, so
    #     models pulled by the service end up owned by a random uid and stop
    #     working after the next boot;
    #   - services.ollama.user does not avoid that, because
    #     nixos/modules/services/misc/ollama.nix emits User=/Group= *and*
    #     DynamicUser=yes in the same unit (lines 229 and 235), which systemd
    #     refuses.
    #
    # /dev/dri/renderD128 is world-writable here, so a user service gets GPU
    # access without needing the render or video groups.
    #
    # users.users.maj.linger (see nixosModules.maj) starts this at boot; without
    # it the daemon only comes up at login.
    # The CLI and the daemon are the same binary, so the module ships the package
    # too; always the ROCm build on this AMD system so a hand-run `ollama serve`
    # cannot silently start a CPU-only daemon.
    home.packages = [package];

    systemd.user.services.ollama = {
      Unit = {
        Description = "Ollama local LLM server";
        After = ["network-online.target"];
        Wants = ["network-online.target"];
      };

      Service = {
        Type = "exec";
        Restart = "on-failure";
        ExecStart = "${lib.getExe package} serve";

        Environment = [
          "OLLAMA_HOST=127.0.0.1:11434"
          "OLLAMA_KEEP_ALIVE=0"

          # Set the global default context length to 128k
          "OLLAMA_CONTEXT_LENGTH=131072"

          # REQUIRED FOR 128K: Compresses context memory so it fits in 16GB VRAM
          "OLLAMA_FLASH_ATTENTION=1"

          # 'q4_0' saves ~75% VRAM; use 'q8_0' for slightly better logic at ~50% savings
          "OLLAMA_KV_CACHE_TYPE=q4_0"
        ];
      };

      Install.WantedBy = ["default.target"];
    };
  };
}
