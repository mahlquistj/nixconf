{
  flake.homeModules.git = {...}: {
    programs.git = {
      enable = true;

      # Installs git-lfs machine-wide and runs `git lfs install` (sets the global
      # filter.lfs.* clean/smudge/process config). Must be available for every git
      # invocation, not only inside the project's nix develop shell.
      lfs.enable = true;

      settings = {
        push.autoSetupRemote = true;
      };
    };
  };
}
