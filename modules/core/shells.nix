{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.shells = {
    pkgs,
    lib,
    ...
  }: {
    # Bash completion lookups. Home Manager sources bash-completion from the
    # user side (programs.bash.enableCompletion), but the completion
    # definitions of system-installed packages are only found when the
    # /share/bash-completion paths of system packages are linked into the
    # system profile.
    environment.pathsToLink = [ "/share/bash-completion" ];
  };
}
