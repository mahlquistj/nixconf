{inputs, ...}: {
  flake.homeModules.neovim = {
    config,
    lib,
    pkgs,
    ...
  }: {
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

        # MATUGEN MISSING - colourscheme; the old Catppuccin theme/style is gone
        # with catppuccin and needs to be driven by the Matugen palette instead.
        theme = {
          enable = false;
          transparent = true;
        };

        luaConfigPre = /* lua */ ''
          vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(), { bufnr })
        '';
      };
    };
  };
}
