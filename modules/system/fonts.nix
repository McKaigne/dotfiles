let
  style = import ../appearance/_style.nix;
in {
  nixos.base = {pkgs, ...}: let
    py = pkgs.python3Packages;
    standardstreams = py.buildPythonPackage rec {
      pname = "standardstreams";
      version = "0.2.0";
      format = "setuptools";
      src = py.fetchPypi {
        inherit pname version;
        hash = "sha256-hlDYkHOvMQPbHGXGcGcFdJ85WShqYkbBbP1RzLrxK0s=";
      };
      doCheck = false;
    };
    font-line = py.buildPythonApplication rec {
      pname = "font-line";
      version = "3.1.4";
      format = "setuptools";
      src = py.fetchPypi {
        inherit pname version;
        hash = "sha256-IdjWSqgz/CN3YNjyluVfxa1v8xV9uSZ58ukUUemryMY=";
      };
      dependencies = [py.commandlines standardstreams py.fonttools];
      doCheck = false;
    };
    # Victor Mono's italics with a 10% line gap, so lines that hold italic
    # text are no taller than Roboto Mono's (`font-line percent 10`).
    victor-mono-italic = pkgs.runCommand "victor-mono-italic-${pkgs.victor-mono.version}" {
      nativeBuildInputs = [font-line];
    } ''
      mkdir -p $out/share/fonts/truetype work
      cp ${pkgs.victor-mono}/share/fonts/truetype/VictorMono-*Italic.ttf work/
      chmod u+w work/*
      font-line percent 10 work/*.ttf
      cp work/*-linegap10.ttf $out/share/fonts/truetype/
    '';
  in {
    fonts.packages = with pkgs; [
      jetbrains-mono
      nerd-fonts.jetbrains-mono
      noto-fonts
      noto-fonts-color-emoji
      noto-fonts-cjk-sans
      roboto-mono
      nerd-fonts.roboto-mono
      # Emacs Org prose (NANO writer): Roboto Slab body, Roboto headings.
      roboto
      roboto-slab
      inconsolata
      victor-mono-italic
    ];

    # Roboto Mono for sans, serif and monospace, so apps without their own font follow it.
    fonts.fontconfig.defaultFonts = {
      sansSerif = [style.font style.iconFont "Noto Sans"];
      serif = [style.font style.iconFont "Noto Serif"];
      monospace = [style.font style.iconFont];
      emoji = ["Noto Color Emoji"];
    };
  };
}
