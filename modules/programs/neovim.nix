{inputs, ...}: {
  flake.homeModules.neovim = {
    config,
    lib,
    pkgs,
    ...
  }: let
    # Where matugen drops the generated palette.
    #
    # Deliberately NOT the upstream README's ~/.config/nvim/generated.lua: nvf
    # installs the whole config directory as a read-only store symlink, so nothing
    # can write there. Neovim's own cache dir is writable and needs no runtimepath
    # trickery, because the palette is loaded with an absolute `dofile`.
    matugenPalette = "${config.xdg.cacheHome}/nvim/matugen.lua";

    # Neovim cannot hot-reload a colourscheme on its own, so the upstream
    # integration registers a SIGUSR1 autocmd and asks matugen to signal the
    # running instances (see templates/neovim/README.md).
    #
    # Must exit 0 even when no nvim is running: matugen 4.2 propagates a failing
    # post_hook as its own error, and pkill exits 1 when nothing matched.
    #
    # Absolute binaries, because this runs as a Matugen post_hook from a systemd
    # user service whose PATH holds only jq/coreutils/skwd/apply-colors -- no
    # procps and not even the home-manager profile bin. Bare `pgrep` made the
    # guard silently false, so nothing was ever signalled.
    #
    # Two process names: nvf's wrapper execs the editor as `.nvim-wrapped`, so
    # matching only `nvim` hits mnw's `--embed` helper and never the instance
    # holding the Signal autocmd.
    procpsPgrep = lib.getExe' pkgs.procps "pgrep";
    procpsPkill = lib.getExe' pkgs.procps "pkill";

    reloadNeovim =
      pkgs.writeShellScript "nvim-matugen-reload"
      /*
      bash
      */
      ''
        for name in nvim .nvim-wrapped; do
          if ${procpsPgrep} -x "$name" >/dev/null 2>&1; then
            ${procpsPkill} -USR1 -x "$name" || true
          fi
        done
        exit 0
      '';
  in {
    imports = [inputs.nvf.homeModules.default];

    programs.nvf = {
      enable = true;

      settings.vim = {
        package = pkgs.neovim-unwrapped;

        vimAlias = true;
        viAlias = true;

        globals = {mapleader = ",";};

        presence.neocord.enable = true;

        ui = {
          noice = {
            enable = true;
            setupOpts.presets.lsp_doc_border = true;
          };
        };

        options = {
          tabstop = 4;
          shiftwidth = 4;
          exrc = true;
        };

        utility = {
          surround.enable = true;
          yazi-nvim = {
            enable = true;
            mappings = {
              openYazi = "<leader>cc";
              openYaziDir = "<leader>cd";
              yaziToggle = "<leader>cl";
            };
            setupOpts.open_for_directories = true;
          };
        };

        git.enable = true;

        telescope.enable = true;

        statusline.lualine = {
          enable = true;
          # breadcrumbs moved under lualine in current nvf
          integrations.breadcrumbs.nvim-navic.enable = true;
          setupOpts.options.refresh.statusline = 100;
          # Derive the bar from the base16 palette, which is what matugen
          # re-applies. The reload entry below still has to refresh lualine,
          # because its highlights are created from those values at setup time.
          setupOpts.options.theme = "base16";
        };

        autocomplete.blink-cmp = {
          enable = true;
          sourcePlugins.emoji.enable = true;
        };

        autopairs.nvim-autopairs.enable = true;

        binds.whichKey = {
          enable = true;
          setupOpts.replace = {"<leader>" = "LEADER";};
        };

        lsp = {
          enable = true;
          formatOnSave = true;
          lspkind.enable = true;

          # qmlls reads its project settings from a .qmlls.ini at the workspace
          # root, and its default root guess for files in this repo is the repo
          # itself (via .git) -- the wrong place. Pin it to the deployed
          # quickshell config dir instead: that dir's .qmlls.ini is seeded once
          # (empty) and then *owned by quickshell*, which rewrites it on every
          # shell start/reload with the engine's own store import paths (the
          # only thing that makes bare qmlls resolve QtQuick/Quickshell on
          # NixOS) plus a buildDir mirror exposing the virtual `qs` module.
          # Side effect: *every* QML buffer, anywhere on the machine, joins
          # this project -- scratch files resolve too. See the LSP note in
          # modules/shells/quickshell.nix.
          servers.qmlls.root_dir = "${config.xdg.configHome}/quickshell";
        };

        formatter.conform-nvim.enable = true;

        languages = {
          enableFormat = true;
          enableTreesitter = true;
          enableExtraDiagnostics = true;

          markdown = {
            enable = true;
            extensions.render-markdown-nvim.enable = true;
          };
          rust = {
            enable = true;
            extensions.crates-nvim.enable = true;
          };

          qml.enable = true;
          css.enable = true;
          typescript.enable = true;
          nix.enable = true;
          python.enable = true;
          yaml.enable = true;
        };

        comments.comment-nvim.enable = true;
        notes.todo-comments.enable = true;

        visuals.indent-blankline.enable = true;

        # Palette. Matugen owns the colours, but it does so through nvf's native
        # base16 support: nvf pins RRethy/base16-nvim, whose setup() call is the
        # exact thing the upstream matugen template emits, so the generated file
        # simply re-runs it with the live wallpaper colours.
        #
        # The 16 colours here are only the fallback: they are what you see before
        # the first matugen run, and in environments that never receive one
        # (ssh, TTY). They are the catppuccin/mocha base16 scheme, i.e. roughly
        # what this config looked like before the palette went dynamic.
        theme = {
          enable = true;
          name = "base16";
          # base16's setup ignores `transparent` (only themes that advertise it
          # in supported-themes.nix honour it), so transparency is applied by the
          # lua entry below instead.
          transparent = true;
          base16-colors = {
            base00 = "#1e1e2e";
            base01 = "#181825";
            base02 = "#313244";
            base03 = "#45475a";
            base04 = "#585b70";
            base05 = "#bac2de";
            base06 = "#a6adc8";
            base07 = "#cdd6f4";
            base08 = "#f5e0dc";
            base09 = "#f8bd96";
            base0A = "#f9e2af";
            base0B = "#a6e3a1";
            base0C = "#94e2d5";
            base0D = "#89b4fa";
            base0E = "#cba6f7";
            base0F = "#b4befe";
          };
        };

        # A DAG entry, not a plain string: it has to land after nvf's `theme`
        # entry (so the generated palette wins over the fallback) but before the
        # plugin configs, which is exactly where nvf puts its own
        # `vim.highlight` overrides. Passing a bare string would be appended
        # somewhere in the middle of that ordering.
        luaConfigRC.matugen = {
          after = ["theme"];
          before = ["lazyConfigs" "pluginConfigs" "extraPluginConfigs"];
          data = /* lua */ ''
            local matugen_file = "${matugenPalette}"

            local function set_transparent()
              -- base16-colorscheme paints Normal with base00, which would hide
              -- the translucent terminal behind the window. nvf's
              -- `vim.theme.transparent` is ignored by this theme (only themes
              -- listing it in supported-themes.nix honour it), so clear it here
              -- -- on both the generated palette and the Nix-time fallback.
              -- Read-modify-write: nvim_set_hl replaces the entire definition and
              -- has no `inherit` key (that one belongs to nvim_get_hl), so writing
              -- `{ bg = "NONE" }` alone would also drop the group's foreground.
              for _, group in ipairs({
                "Normal",
                "NormalNC",
                "EndOfBuffer",
                "SignColumn",
                "FoldColumn",
              }) do
                local hl = vim.api.nvim_get_hl(0, { name = group })
                hl.bg = "NONE"
                vim.api.nvim_set_hl(0, group, hl)
              end
            end

            local function apply_matugen()
              -- No palette yet (first boot, or matugen never ran): keep the
              -- fallback nvf installed.
              if vim.fn.filereadable(matugen_file) == 1 then
                dofile(matugen_file)
              end

              set_transparent()

              -- Re-applying base16 clobbers the lualine highlights derived from
              -- it, so the bar has to be re-derived.
              pcall(function() require("lualine").refresh() end)
            end

            -- base16 applies its palette outside of the dofile above and re-applies
            -- it on colourscheme events, so clearing once here is not enough.
            vim.api.nvim_create_autocmd({ "ColorScheme", "VimEnter" }, {
              desc = "Keep the editor background transparent for Matugen",
              callback = set_transparent,
            })

            vim.api.nvim_create_autocmd("Signal", {
              pattern = "SIGUSR1",
              callback = apply_matugen,
              desc = "Re-apply the Matugen palette",
            })

            apply_matugen()
          '';
        };

        # Kept from the original port (toggles LSP inlay hints).
        luaConfigPre = /* lua */ ''
          vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(), { bufnr })
        '';
      };
    };

    theme.matugen.templates.neovim = {
      # Vendored: upstream neovim/template.lua puts Material *container* roles in
      # base0C/0D/0E, which are background fills and made ~90 highlight groups
      # near-invisible. See modules/templates/neovim.lua for the measurements.
      source = ../templates/neovim.lua;
      output_path = matugenPalette;
      post_hook = "${reloadNeovim}";
    };
  };
}
