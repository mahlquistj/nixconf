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
      ];

      # MATUGEN MISSING - colors can come from the Matugen palette once it is
      # exposed to the shell (fzf accepts --color bg,fg,...).
    };
  };
}
