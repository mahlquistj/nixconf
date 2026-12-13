{
  self,
  inputs,
  ...
}: {
  flake.homeModules.kitty = {
    config,
    lib,
    ...
  }: {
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
    };
  };
}
