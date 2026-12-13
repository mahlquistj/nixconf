{
  flake.nixosModules.yubikey = {pkgs, ...}: {
    services = {
      udev = {
        packages = with pkgs; [
          yubikey-personalization
        ];
        extraRules = ''
          ACTION=="remove",\
           ENV{ID_FIDO_TOKEN}=="1",\
           ENV{ID_VENDOR_FROM_DATABASE}=="Yubico.com",\
           RUN+="${pkgs.systemd}/bin/loginctl lock-sessions"
        '';
      };
      pcscd.enable = true;
    };

    programs.gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };

    environment.systemPackages = with pkgs; [
      yubioath-flutter
      yubikey-manager
      pcsc-tools
    ];

    programs.ssh.enableAskPassword = true;

    security.pam = {
      u2f = {
        enable = true;
        control = "sufficient";
      };

      services = {
        login.u2fAuth = true;
        sudo.u2fAuth = true;
      };
    };
  };
}
