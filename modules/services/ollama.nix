{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.ollama = {
    config,
    lib,
    pkgs,
    ...
  }: {
    # Runs as the system-wide `ollama` service (the home module set has no
    # `services.ollama` option), so models live under the service's models dir
    # and the daemon is available to every user.
    services.ollama = {
      enable = true;
      port = 11434;

      # ROCm build so AMD acceleration is active; override on non-ROCm hosts
      package = lib.mkDefault pkgs.ollama-rocm;

      environmentVariables = {
        OLLAMA_KEEP_ALIVE = "0";

        # Set the global default context length to 128k
        OLLAMA_CONTEXT_LENGTH = "131072";

        # REQUIRED FOR 128K: Compresses context memory so it fits in 16GB VRAM
        OLLAMA_FLASH_ATTENTION = "1";

        # 'q4_0' saves ~75% VRAM; use 'q8_0' for slightly better logic at ~50% savings
        OLLAMA_KV_CACHE_TYPE = "q4_0";
      };
    };
  };
}
