{ inputs, ... }:
{
  flake.homeModules.octotype = {
    pkgs,
    ...
  }: {
    # Typing trainer. Ported byte-for-byte from home/shared/default.nix:146-282.
    # The upstream flake exposes a per-system package, so `pkgs` is used to pick it.
    home.packages = [ inputs.octotype.packages.${pkgs.stdenv.hostPlatform.system}.default ];

    xdg.configFile = {
      # MATUGEN MISSING - these are the Catppuccin Mocha hexes from the old
      # config. matugen-themes has no octotype template, so one must be added
      # (ask first) or the palette injected some other way.
      "octotype/config.toml" = {
        force = true;
        text = ''
          [theme]
          spinner_color = "#f9e2af"
          spinner_symbol = "BrailleSix"

          [theme.text]
          success = "#a6e3a1"
          warning = "#f9e2af"
          error = "#f38ba8"
          highlight = "#89b4fa"

          [theme.plot]
          raw_wpm = "#cdd6f4"
          actual_wpm = "#f9e2af"
          accuracy = "#cdd6f4"
          errors = "#f38ba8"
          scatter_symbol = "Dot"
          line_symbol = "Braille"

          [statistic]
          save_enabled = true
          history_limit = 10
        '';
      };
      "octotype/sources/gibberish.toml" = {
        force = true;
        text = ''
          [meta]
          name = "Gibberish"
          description = "Supplies random characters"
          command = [
              "sh",
              "./gibberish.sh",
              "{total words}",
              "{word length}",
          ]
          output = "default"
          network_required = false
          required_tools = [
              "tr",
              "head",
              "fold",
          ]

          [parameters."total words"]
          min = 1
          max = 30
          step = 1
          default = 10

          [parameters."word length"]
          min = 2
          max = 15
          step = 1
          default = 5
        '';
      };
      "octotype/sources/gibberish.sh" = {
        force = true;
        text = ''
          sleep 5 && tr -dc 'a-zA-Z0-9' < /dev/urandom | head -c $(($1 * $2)) | fold -w $2
        '';
      };
      "octotype/sources/brownfox.toml" = {
        force = true;
        text = ''
          [meta]
          name = "BrownFox"
          description = "The quick brown fox"
          command = [
            "sh",
            "./brownfox.sh"
          ]
          required_tools = ["echo"]
        '';
      };
      "octotype/sources/brownfox.sh" = {
        force = true;
        text = ''
          sleep 2 && echo "The quick brown fox jumps over the lazy dog, testing my typing speed with every leap, but I'll soon catch up."
        '';
      };
      "octotype/modes/default.toml" = {
        force = true;
        text = ''
          [meta]
          name = "Default"
          description = "The default typing trainer experience"
        '';
      };
      "octotype/modes/perfectionism.toml" = {
        force = true;
        text = ''
          [meta]
          name = "Perfectionism"
          description = "Don't make any mistakes!"

          [conditions]
          allow_errors = false
        '';
      };
      "octotype/modes/wordcount.toml" = {
        force = true;
        text = ''
          [meta]
          name = "WordCount"
          description = "Type an amount of correct words"

          [parameters."words to type"]
          min = 10
          step = 10
          default = 60

          [conditions]
          words_typed = "{words to type}"
        '';
      };
      "octotype/modes/timed.toml" = {
        force = true;
        text = ''
          [meta]
          name = "Timed"
          description = "Type the words before the time runs out!"

          [parameters.time]
          min = 10
          step = 1
          default = 30

          [conditions]
          time = "{time}"
        '';
      };
    };
  };
}
