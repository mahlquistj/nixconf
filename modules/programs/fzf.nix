{
  flake.homeModules.fzf = {
    config,
    lib,
    pkgs,
    ...
  }: {
    programs.fzf = {
      enable = true;

      # ble.sh owns the line editor, so its integrations provide the fzf
      # widgets (see homeModules.bash): `integration/fzf-completion` supplies
      # `ble/widget/fzf-complete` and `integration/fzf-key-bindings` supplies
      # Ctrl-T/Alt-C. Turning the fzf module's own bash integration on would
      # source fzf's key-bindings.bash/completion.bash on top of that.
      enableBashIntegration = false;

      # Ctrl-R goes to Atuin; an empty command is the supported way to drop
      # fzf's binding and avoids the fzf/atuin Ctrl-R conflict warning.
      historyWidget.command = "";

      defaultOptions = [
        "--layout=reverse"
        "--border"
        "--height=40%"

        # Palette indices, not hexes: fzf resolves 0-255 through the terminal
        # palette, so these follow Matugen the moment kitty reloads colors.conf
        # -- same trick as the starship palette, and no template needed.
        # Slots are the ones matugen-themes reserves in kitty-colors.conf.
        #
        # Key names are the fzf 0.75 spellings (verified against its man page):
        # the old attribute keys current/matched/mark no longer parse, and the
        # current line is fg+/bg+/hl+ with hl covering matches on other lines.
        "--color=bg:0,fg:7" # surface / on_surface
        "--color=fg+:7" # text on the current line
        "--color=bg+:8" # surface_variant on the current line
        "--color=hl+:254" # primary, match on the current line
        "--color=hl:250" # tertiary, match on other lines
        "--color=selected-fg:252" # secondary, tab-selected lines
        "--color=border:15" # on_surface_variant
        "--color=pointer:254"
        "--color=gutter:250"
        "--color=header:252" # secondary
        "--color=spinner:254"
      ];
    };
  };
}
