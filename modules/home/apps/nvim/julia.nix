{
  # Everything Neovim needs for Julia. Merged into the nvim module's settings
  flake.modules.homeManager."nvim/julia" = {
    config,
    pkgs,
    lib,
    ...
  }: let
    # One environment for the formatter and the language server. Resolved and
    # precompiled into the Nix store; no ~/.julia involvement
    juliaEnv = pkgs.julia-bin.withPackages ["JuliaFormatter" "LanguageServer"];

    julia-language-server = pkgs.writeShellApplication {
      name = "julia-language-server";
      runtimeInputs = [juliaEnv];
      text = ''
        # withPackages points these two at the server's own environment. Drop them
        # once the server is loaded, so that it looks at the open project or at the
        # default environment instead.
        exec julia --startup-file=no --history-file=no -e '
          using LanguageServer
          delete!(ENV, "JULIA_PROJECT")
          delete!(ENV, "JULIA_LOAD_PATH")
          runserver()
        '
      '';
    };

    lspmuxSocket = "${config.xdg.stateHome}/lspmux.sock";
  in {
    # Keeps the language server running after Neovim closes, and shares it between
    # Neovim windows
    home.packages = [pkgs.lspmux];

    xdg.configFile."lspmux/config.toml".source = (pkgs.formats.toml {}).generate "lspmux.toml" {
      # A socket in our home directory; the default is a TCP port open to all local users
      listen = lspmuxSocket;
      connect = lspmuxSocket;
      instance_timeout = 3600; # stop a server after an hour without a client
    };

    systemd.user.services.lspmux = {
      Unit.Description = "Language server multiplexer";
      Service = {
        ExecStart = "${lib.getExe pkgs.lspmux} server";
        Restart = "on-failure";
      };
      Install.WantedBy = ["default.target"];
    };

    programs.neovim = {
      plugins = [pkgs.vimPlugins.julia-vim];

      initLua = ''
        -- Julia: format on save. conform's setup() adds to these tables, so it doesn't
        -- matter which of the two runs first
        require("conform").formatters_by_ft.julia = { "juliaformatter" }
        require("conform").formatters.juliaformatter = {
          command = "${juliaEnv}/bin/julia",
          -- Reads the buffer from stdin, so it has to be told where to look for
          -- .JuliaFormatter.toml
          args = function(_, ctx)
            return { "--startup-file=no", "-m", "JuliaFormatter", "--config-dir=" .. ctx.dirname }
          end,
        }

        -- Julia: language server
        vim.lsp.config("julials", {
          cmd = { "lspmux", "client", "--server-path", "${lib.getExe julia-language-server}" },
          before_init = function(params)
            -- The server quits when the editor with this process ID does
            params.processId = vim.NIL
            -- lspmux 0.3.0 can't read the empty value that Neovim sends for a loose file
            if params.workspaceFolders == vim.NIL then
              params.workspaceFolders = nil
            end
          end,
          on_attach = function(client, bufnr)
            -- A running server only sends warnings when they change, so ask for the current ones
            local uri = vim.uri_from_bufnr(bufnr)
            client:request("textDocument/diagnostic", { textDocument = { uri = uri } }, function(err, result, ctx)
              if not err and result and result.items then
                vim.lsp.handlers["textDocument/publishDiagnostics"](nil, { uri = uri, diagnostics = result.items }, ctx)
              end
            end, bufnr)
          end,
        })
        vim.lsp.enable("julials")
      '';
    };
  };
}
