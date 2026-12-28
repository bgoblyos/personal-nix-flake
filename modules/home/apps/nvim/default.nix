{
  flake.modules.homeManager.nvim = {pkgs, ...}: {
    programs.neovim = {
      enable = true;
      defaultEditor = true;
      viAlias = true;
      vimAlias = true;

      extraPackages = with pkgs; [
        alejandra # Nix formatter
        clang-tools # C/C++ (clang-format)
        ruff # Python formatter/linter
        jq # JSON formatter
        verible # Verilog/SystemVerilog formatter
        slang-server # langauge server for (System)Verilog
        ty # Python language server
        nixd # Nix language server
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
                 json = { "jq" },
                 verilog = { "verible" },
                 systemverilog = { "verible" },
              },
              format_on_save = {
                timeout_ms = 3000,
                lsp_format = "fallback",
              },
              formatters = {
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

        nvim-lspconfig
        slang-server-nvim

        {
          plugin = blink-cmp;
          type = "lua";
          config = ''
            require("blink.cmp").setup({
              -- Show the documentation of the selected item, e.g. a module's port list
              completion = { documentation = { auto_show = true } },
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

        -- Take packages and options from the flake that nh uses
        local flake = '(builtins.getFlake (builtins.getEnv "NH_FLAKE"))'
        vim.lsp.config("nixd", {
          settings = {
            nixd = {
              nixpkgs = { expr = "import " .. flake .. ".inputs.nixpkgs { }" },
              options = {
                nixos = { expr = flake .. '.nixosConfigurations."2700X-PC".options' },
                ["home-manager"] = { expr = flake .. '.homeConfigurations."bence@7900-PC".options' },
              },
            },
          },
        })

        vim.lsp.enable({ "slang_server", "clangd", "ty", "ruff", "nixd" })

        vim.diagnostic.config({ virtual_text = true }) -- show messages next to the code

        -- Neovim guesses the language of .v files from their content (Verilog, V or Coq)
        -- and doesn't recognise .vh, so set both explicitly
        vim.filetype.add({
          extension = { v = "verilog", vh = "verilog" },
        })
      '';
    };
  };
}
