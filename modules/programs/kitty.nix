{
  self,
  inputs,
  ...
}: {
  flake.homeModules.kitty = {
    config,
    lib,
    pkgs,
    ...
  }: let
    kittyPackage = config.programs.kitty.package;

    # matugen only rewrites colors.conf; a running kitty keeps the palette it
    # read at startup. Pushing the new colours over the remote control socket
    # repaints existing windows and their scrollback without a config reload,
    # which the starship palette now relies on: its colours are palette indices,
    # so they only look right once the terminal's slots 232-255 are current.
    #
    # listen_on contains {kitty_pid}, so every instance gets its own socket and
    # we push to all of them. Nothing here may fail the hook -- no kitty running
    # is the normal case -- so the script always exits 0.
    reloadColors = pkgs.writeShellScript "kitty-apply-palette" ''
      set -uo pipefail

      colors="${config.xdg.configHome}/kitty/colors.conf"
      runtime="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
      kitty="${kittyPackage}/bin/kitty"

      [ -f "$colors" ] || exit 0
      [ -x "$kitty" ] || exit 0

      for sock in "$runtime"/kitty-*.sock; do
        [ -S "$sock" ] || continue
        "$kitty" @ --to "unix:$sock" set-colors --all --configured "$colors" \
          >/dev/null 2>&1 || echo "kitty-apply-palette: $sock did not accept the palette" >&2
      done

      exit 0
    '';
  in {
    programs.kitty = {
      enable = true;

      settings = {
        # Fonts. `settings` is a plain attrset (attrsOf (oneOf [str int float
        # bool])), so these cannot be lib.mkDefault; override them through
        # theme.fonts / theme.fontSizes instead.
        font_size = config.theme.fontSizes.terminal;
        font_family = ''family="${config.theme.fonts.terminal.name}" style="Regular"'';
        bold_font = ''family="${config.theme.fonts.terminal.name}" style="Bold"'';
        italic_font = ''family="${config.theme.fonts.terminal.name}" style="Italic"'';
        bold_italic_font = ''family="${config.theme.fonts.terminal.name}" style="Bold Italic"'';

        # Cursor: block that keeps blinking
        cursor_shape = "block";
        cursor_shape_unfocused = "hollow";
        cursor_blink_interval = 0.7;
        cursor_stop_blinking_after = 0.0;

        # Window
        background_opacity = config.theme.opacity.terminal;
        hide_window_decorations = true;
        window_padding_width = 10;
        placement_strategy = "top-left";

        # Scrolling
        scrollback_lines = 10000;
        wheel_scroll_multiplier = 1.0;

        # Mouse: hide the pointer as soon as you type
        mouse_hide_wait = -1.0;

        # Remote control, used only to re-apply the palette on the fly (see
        # reloadColors above). socket-only means commands arriving over the
        # socket are accepted while commands sent to a window's TTY are refused,
        # so programs running *inside* a kitty window still cannot drive it.
        # Access is then bounded by the socket's permissions: it lives in
        # $XDG_RUNTIME_DIR, which is mode 0700 and private to this user.
        allow_remote_control = "socket-only";
        listen_on = ''unix:''${XDG_RUNTIME_DIR}/kitty-{kitty_pid}.sock'';
      };

      keybindings = {
        "ctrl+alt+shift+t" = "new_os_window_with_cwd";
        "ctrl+alt+shift+q" = "quit";
      };

      extraConfig = ''
        include colors.conf
      '';
    };

    # Producer for the `include colors.conf` above: matugen-themes ships the
    # template, so only the registration lives here.
    theme.matugen.templates.kitty = {
      upstream = "kitty-colors.conf";
      output_path = "${config.xdg.configHome}/kitty/colors.conf";
      post_hook = "${reloadColors}";
    };
  };
}
