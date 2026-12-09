{pkgs, ...}: {
  programs.chromium = {
    enable = true;
    package = pkgs.chromium.override {enableWideVine = true;};

    commandLineArgs = [
      "--enable-features=UseOzonePlatform"
      "--ozone-platform=wayland"
    ];

    extensions = [
      {id = "fdjamakpfbbddfjaooikfcpapjohcfmg";} # Dashlane
      {id = "dbepggeogbaibhgnhhndojpepiihcmeb";} # Vimium
      {id = "leohhkagdnmgbpfbnflhjmnpcjpcjmgm";} # Vimium new tab
      {id = "cjpalhdlnbpafiamejdnhcphjbkeiagm";} # uBlock Origin
      {id = "kcmipingpfbohfjckomimmahknoddnke";} # Vicinae
      {id = "khncfooichmfjbepaaaebmommgaepoid";} # Unhook
      {id = "bbeaicapbccfllodepmimpkgecanonai";} # Blocktube
    ];
  };

  xdg = {
    enable = true;
  };
}
