{
  flake.modules.homeManager.nvim = {
    config,
    pkgs,
    ...
  }: {
    programs.neovim = {
      enable = true;
      defaultEditor = true;
      viAlias = true;
      vimAlias = true;

      extraPackages = with pkgs; [
        alejandra # Nix formatter
        clang-tools # C/C++ (clang-format)
        ruff # Python formatter/linter
        julia # Julia runtime (for JuliaFormatter)
        jq # JSON formatter
        verible # Verilog/SystemVerilog formatter
      ];

      plugins = with pkgs.vimPlugins; [
        # Appearance & UI
        {
          plugin = gruvbox-nvim;
          type = "lua";
          config = ''
            require('gruvbox').setup({})
            vim.cmd("colorscheme gruvbox")
          '';
        }

        {
          plugin = lualine-nvim;
          type = "lua";
          config = ''
            require('lualine').setup({
              options = { theme = 'gruvbox' }
            })
          '';
        }

        # Treesitter
        nvim-treesitter.withAllGrammars

        # Language support & UI helpers
        julia-vim

        # Code Folding (ufo + promise-async dependency)
        promise-async
        {
          plugin = nvim-ufo;
          type = "lua";
          config = ''
            vim.o.foldcolumn = '1'
            vim.o.foldlevel = 99
            vim.o.foldlevelstart = 99
            vim.o.foldenable = true

            require('ufo').setup({
              provider_selector = function(bufnr, filetype, buftype)
                return {'treesitter', 'indent'}
              end
            })
          '';
        }

        {
          plugin = conform-nvim;
          type = "lua";
          config = ''
            require("conform").setup({
              formatters_by_ft = {
                 nix = { "alejandra" },
                 fish = { "fish_indent" },
                 c = { "clang_format" },
                 python = { "ruff_format" },
                 julia = { "juliaformatter" },
                 json = { "jq" },
                 verilog = { "verible" },
                 systemverilog = { "verible" },
              },
              format_on_save = {
                timeout_ms = 3000,
                lsp_format = "fallback",
              },
              formatters = {
                juliaformatter = {
                  command = "julia-formatter",
                  args = { "$FILENAME" },
                  stdin = false,
                },
                verible = {
                  prepend_args = {
                    -- Report syntax errors instead of silently skipping the file
                    "--failsafe_success=false",
                    -- Indent ports and parameters by 2 spaces, not 4
                    "--port_declarations_indentation=indent",
                    "--formal_parameters_indentation=indent",
                    "--named_port_indentation=indent",
                    "--named_parameter_indentation=indent",
                    -- Keep hand-aligned columns in port lists and case items
                    "--port_declarations_alignment=preserve",
                    "--case_items_alignment=preserve",
                  },
                },
              },
            })
          '';
        }
      ];

      # Global options & theme
      initLua = ''
        vim.opt.tabstop = 4
        vim.opt.shiftwidth = 4
        vim.opt.number = true
        vim.opt.relativenumber = true

        -- Neovim guesses the language of .v files from their content (Verilog, V or Coq)
        -- and doesn't recognise .vh, so set both explicitly
        vim.filetype.add({
          extension = { v = "verilog", vh = "verilog" },
        })
      '';
    };
  };
}
