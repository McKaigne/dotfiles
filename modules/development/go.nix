{
  flake.modules.homeManager.development = {pkgs, ...}: {
    home.packages = with pkgs; [
      go
      gopls
      gofumpt
      golangci-lint
      templ
      htmx-lsp
    ];
  };
}
