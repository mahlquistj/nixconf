{
  self,
  inputs,
  ...
}: {
  flake = {
    nixosModules.niri = {pkgs, ...}: {
      programs = {
        xwayland.enable = true;
        niri = {
          enable = true;
          # Git build: the nixpkgs 26.04 release predates the SHM screencast
          # fallback (niri-wm/niri#1791), so its DMA-BUF-only PipeWire offers
          # fail negotiation ("no more input formats") with clients like
          # OBS/GStreamer/Discord that can't take niri's dmabuf modifiers.
          # See the `niri` input comment in flake.nix for when this can be
          # dropped: once nixpkgs ships a niri newer than 26.04.
          # (`inputs` is closed over from the flake-parts module args.)
          package = inputs.niri.packages.${pkgs.system}.niri;
        };
      };

      xdg.portal = {
        enable = true;

        extraPortals = with pkgs; [
          xdg-desktop-portal-gtk
          xdg-desktop-portal-gnome
        ];

        config = {
          niri = {
            default = ["gnome" "gtk"];
            "org.freedesktop.impl.portal.ScreenCast" = ["gnome"];
            "org.freedesktop.impl.portal.RemoteDesktop" = ["gnome"];
            "org.freedesktop.impl.portal.Screenshot" = ["gtk"];
            "org.freedesktop.impl.portal.FileChooser" = ["gtk"];
            "org.freedesktop.impl.portal.Access" = ["gtk"];
            "org.freedesktop.impl.portal.Notification" = ["gtk"];
          };
        };
      };
    };

    homeModules.niri = {
      pkgs,
      config,
      lib,
      ...
    }: {
      home.packages = with pkgs; [
        xwayland-satellite
        brightnessctl
        playerctl
      ];

      # Colours are rendered into colors.kdl by Matugen rather than baked into the
      # config home-manager generates. niri watches included files and live-reloads
      # them, so a wallpaper change recolours borders/rings without a restart.
      # The section merges property-by-property, and this module sets no colour
      # properties of its own, so nothing here is shadowed.
      theme.matugen.templates.niri = {
        upstream = "niri-colors.kdl";
        output_path = "${config.xdg.configHome}/niri/colors.kdl";
      };

      wayland = {
        windowManager.niri = {
          enable = true;
          settings = {
            # `optional` keeps `niri validate` happy in home-manager's build sandbox,
            # where the Matugen output does not exist yet; without it a missing include
            # is a hard parse error and the whole build fails.
            include = {
              _args = ["${config.xdg.configHome}/niri/colors.kdl"];
              _props = {optional = true;};
            };

            prefer-no-csd = {};

            input.focus-follows-mouse = {};

            layout = {
              gaps = lib.mkDefault config.theme.gaps;

              focus-ring = {
                on = {};
                width = lib.mkDefault config.theme.borderWidth;
              };

              tab-indicator.hide-when-single-tab = {};
            };

            blur.passes = 2;

            gestures.hot-corners.off = {};

            # A single window-rule needs no _children: home-manager renders an
            # attrset as a node with children, whereas a *list of attrsets*
            # becomes anonymous `-` nodes, which niri's parser rejects.
            # geometry-corner-radius takes positional args (top-left, top-right,
            # bottom-right, bottom-left), not a block.
            window-rule = {
              opacity = lib.mkDefault config.theme.opacity.default;
              geometry-corner-radius = [
                10.0
                10.0
                10.0
                10.0
              ];
              clip-to-geometry = true;
              draw-border-with-background = false;
              background-effect = {
                blur = true;
                xray = false;
              };
            };

            binds = {
              #------- Actions -------#
              "Mod+Q".close-window = {};
              "Print".screenshot = {};
              "Alt+Print".screenshot-window = {};
              "Ctrl+Print".screenshot-screen = {};
              "Mod+Shift+E".quit = {};
              "Ctrl+Alt+Delete".quit = {};
              "Mod+Shift+Tab".toggle-overview = {};

              # System volume up/down
              "XF86AudioRaiseVolume".spawn = ["wpctl" "set-volume" "-l" "1.25" "@DEFAULT_AUDIO_SINK@" "5%+"];
              "XF86AudioLowerVolume".spawn = ["wpctl" "set-volume" "-l" "1.25" "@DEFAULT_AUDIO_SINK@" "5%-"];

              # Media player
              "Ctrl+XF86AudioRaiseVolume".spawn = ["playerctl" "volume" "0.1+"];
              "Ctrl+XF86AudioLowerVolume".spawn = ["playerctl" "volume" "0.1-"];
              "XF86AudioNext".spawn = ["playerctl" "next"];
              "XF86AudioPrev".spawn = ["playerctl" "previous"];
              "XF86AudioPlay".spawn = ["playerctl" "play-pause"];

              # Mute/Unmute
              "XF86AudioMute".spawn = ["wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"];
              "XF86AudioMicMute".spawn = ["wpctl" "set-mut" "@DEFAULT_AUDIO_SOURCE@" "toggle"];

              # Brightness up/down
              "XF86MonBrightnessUp".spawn = ["brightnessctl" "set" "10%+"];
              "XF86MonBrightnessDown".spawn = ["brightnessctl" "set" "10%-"];

              #------- Navigation -------#
              # Windows
              "Mod+H".focus-column-left = {};
              "Mod+Left".focus-column-left = {};
              "Mod+L".focus-column-right = {};
              "Mod+Right".focus-column-right = {};
              "Mod+J".focus-window-down = {};
              "Mod+Down".focus-window-down = {};
              "Mod+K".focus-window-up = {};
              "Mod+Up".focus-window-up = {};

              # Workspaces
              "Mod+U".focus-workspace-down = {};
              "Mod+Page_Down".focus-workspace-down = {};
              "Mod+I".focus-workspace-up = {};
              "Mod+Page_Up".focus-workspace-up = {};

              # Monitors
              "Mod+Shift+H".focus-monitor-left = {};
              "Mod+Shift+Left".focus-monitor-left = {};
              "Mod+Shift+L".focus-monitor-right = {};
              "Mod+Shift+Right".focus-monitor-right = {};
              "Mod+Shift+J".focus-monitor-down = {};
              "Mod+Shift+Down".focus-monitor-down = {};
              "Mod+Shift+K".focus-monitor-up = {};
              "Mod+Shift+Up".focus-monitor-up = {};

              #------- Movement -------#
              # Window within workspace
              "Mod+Ctrl+H".move-column-left = {};
              "Mod+Ctrl+Left".move-column-left = {};
              "Mod+Ctrl+L".move-column-right = {};
              "Mod+Ctrl+Right".move-column-right = {};
              "Mod+Ctrl+J".move-window-down = {};
              "Mod+Ctrl+Down".move-window-down = {};
              "Mod+Ctrl+K".move-window-up = {};
              "Mod+Ctrl+Up".move-window-up = {};

              # Window to monitor
              "Mod+Ctrl+Shift+H".move-column-to-monitor-left = {};
              "Mod+Ctrl+Shift+Left".move-column-to-monitor-left = {};
              "Mod+Ctrl+Shift+L".move-column-to-monitor-right = {};
              "Mod+Ctrl+Shift+Right".move-column-to-monitor-right = {};
              "Mod+Ctrl+Shift+J".move-column-to-monitor-down = {};
              "Mod+Ctrl+Shift+Down".move-column-to-monitor-down = {};
              "Mod+Ctrl+Shift+K".move-column-to-monitor-up = {};
              "Mod+Ctrl+Shift+Up".move-column-to-monitor-up = {};

              # Window to workspace
              "Mod+Ctrl+U".move-column-to-workspace-down = {};
              "Mod+Ctrl+Page_Down".move-column-to-workspace-down = {};
              "Mod+Ctrl+I".move-column-to-workspace-up = {};
              "Mod+Ctrl+Page_Up".move-column-to-workspace-up = {};

              # Workspace ordering
              "Mod+Shift+U".move-workspace-down = {};
              "Mod+Shift+Page_Down".move-workspace-down = {};
              "Mod+Shift+I".move-workspace-up = {};
              "Mod+Shift+Page_Up".move-workspace-up = {};

              #------- Layouting -------#
              # Window into column
              "Mod+comma".consume-window-into-column = {};
              "Mod+period".expel-window-from-column = {};
              "Mod+bracketleft".consume-or-expel-window-left = {};
              "Mod+bracketright".consume-or-expel-window-right = {};

              # Resizing
              "Mod+R".switch-preset-column-width = {};
              "Mod+Shift+R".switch-preset-window-height = {};
              "Mod+F".maximize-column = {};
              "Mod+C".center-column = {};
              "Mod+minus".set-column-width = "-10%";
              "Mod+equal".set-column-width = "+10%";
              "Mod+Shift+minus".set-window-height = "-10%";
              "Mod+Shift+equal".set-window-height = "+10%";
              "Mod+Ctrl+R".reset-window-height = {};
              "Mod+Shift+F".fullscreen-window = {};

              # Floating
              "Mod+V".toggle-window-floating = {};
              "Mod+Shift+V".switch-focus-between-floating-and-tiling = {};
            };
          };
        };
      };
    };
  };
}
