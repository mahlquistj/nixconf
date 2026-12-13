{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.scarlett2i2 = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.hardware.scarlett2i2.rnnoise;
  in {
    options.hardware.scarlett2i2.rnnoise = {
      enable = lib.mkEnableOption "RNNoise for Scarlett 2i2";

      device = lib.mkOption {
        type = lib.types.nonEmptyStr;
        example = "alsa_input.usb-Focusrite_Scarlett_2i2_4th_Gen_S2X3CBU512BB15-00.HiFi__Mic2__source";
        description = "PipeWire source node to apply noise suppression to.";
      };
    };

    config = {
      # Installed regardless of the rnnoise setting.
      environment.systemPackages = with pkgs; [
        alsa-scarlett-gui # Focusrite Scarlett GUI
        scarlett2 # Focusrite Scarlett firmware management
      ];

      services.pipewire = lib.mkIf cfg.enable {
        extraLadspaPackages = [
          pkgs.rnnoise-plugin
        ];

        extraConfig.pipewire."99-rnnoise-microphone" = {
          "context.modules" = [
            {
              name = "libpipewire-module-filter-chain";

              args = {
                "node.description" = "Noise Suppressed Microphone";
                "media.name" = "Noise Suppressed Microphone";

                "filter.graph" = {
                  nodes = [
                    {
                      type = "ladspa";
                      name = "rnnoise";

                      # Because rnnoise-plugin is in extraLadspaPackages,
                      # PipeWire gets the correct LADSPA_PATH.
                      plugin = "librnnoise_ladspa";

                      label = "noise_suppressor_mono";

                      control = {
                        "VAD Threshold (%)" = 50.0;
                        "VAD Grace Period (ms)" = 200;
                        "Retroactive VAD Grace (ms)" = 0;
                      };
                    }
                  ];
                };

                "capture.props" = {
                  "node.name" = "capture.rnnoise_source";
                  "node.passive" = true;

                  "audio.rate" = 48000;
                  "audio.channels" = 1;
                  "audio.position" = ["MONO"];

                  "target.object" = cfg.device;
                };

                "playback.props" = {
                  "node.name" = "rnnoise_source";
                  "node.description" = "Noise Suppressed Microphone";

                  "media.class" = "Audio/Source";

                  "audio.rate" = 48000;
                  "audio.channels" = 1;
                  "audio.position" = ["MONO"];
                };
              };
            }
          ];
        };
      };
    };
  };
}
