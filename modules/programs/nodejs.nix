{
  flake.homeModules.nodejs = {pkgs, ...}: {
    home.packages = [pkgs.nodejs];

    # Keep global npm installs out of the store
    home.file.".npmrc" = {
      force = true;
      text = ''
        prefix=''${HOME}/.npm-dir
      '';
    };

    home.sessionPath = ["$HOME/.npm-dir/bin"];
  };
}
