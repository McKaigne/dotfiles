{
  flake.modules.homeManager.emacs = {
    config,
    lib,
    pkgs,
    ...
  }: let
    emacs = config.programs.emacs.finalPackage;
    style = import ../../appearance/_style.nix;
    orgDir = "${config.home.homeDirectory}/Areas/Org";
    ghostelDir = "${config.xdg.dataHome}/emacs/ghostel";
    ghostelModule = (pkgs.emacsPackagesFor pkgs.emacs-pgtk).ghostel.module;
    tools = pkgs.buildEnv {
      name = "emacs-tools";
      pathsToLink = ["/bin"];
      paths = with pkgs; [
        git
        fd
        ripgrep
        direnv
        cmark-gfm
        wl-clipboard
        fish-lsp
      ];
    };
    textTypes = [
      "text/plain"
      "text/markdown"
      "text/org"
      "text/x-nix"
      "text/x-csrc"
      "text/x-chdr"
      "text/x-c++src"
      "text/x-c++hdr"
      "text/x-python"
      "text/x-shellscript"
      "application/x-shellscript"
      "text/x-cmake"
      "text/x-makefile"
      "text/x-log"
      "text/csv"
      "application/xml"
      "application/json"
      "application/toml"
      "application/yaml"
      "application/x-yaml"
      "text/x-yaml"
      "text/x-toml"
      "text/x-ini"
      "text/x-tex"
      "text/x-diff"
      "text/x-patch"
      "text/x-readme"
      "text/x-emacs-lisp"
      "text/x-go"
      "text/rust"
      "text/x-rust"
      "text/x-java"
      "text/x-kotlin"
      "text/x-lua"
      "text/x-ruby"
      "application/x-ruby"
      "text/x-perl"
      "application/x-perl"
      "text/x-php"
      "application/x-php"
      "text/x-haskell"
      "text/x-julia"
      "text/x-zig"
      "text/x-sql"
      "application/sql"
      "text/x-gdscript"
      "application/x-gdscript"
      "text/x-glsl"
      "text/css"
      "text/javascript"
      "application/javascript"
      "text/x-typescript"
      "application/x-typescript"
      "text/x-dockerfile"
      "text/x-meson"
      "application/x-desktop"
      "application/x-zerosize"
    ];
    guard = ''
      if [ -n "''${EMACS_DAEMON_CHILD-}" ] && [ -z "''${INSIDE_EMACS-}" ]; then
        echo "''${0##*/}: run from inside Emacs without a terminal, so it would wait on itself; use M-& or a terminal" >&2
        exit 1
      fi
    '';
    launcher = pkgs.writeShellScriptBin "emacs" ''
      args=()
      tty=
      for arg in "$@"; do
        case "$arg" in
          --batch|-Q|-q|--no-init-file|--daemon*|--fg-daemon*|--version|--help)
            exec ${emacs}/bin/emacs "$@"
            ;;
          -nw|--no-window-system) tty=1 ;;
          *) args+=("$arg") ;;
        esac
      done
      ${guard}
      [ -n "''${tty-}" ] && exec ${emacs}/bin/emacsclient --tty "''${args[@]}"
      exec ${emacs}/bin/emacsclient --create-frame "''${args[@]}"
    '';
    client = pkgs.writeShellScriptBin "emacsclient" ''
      args=()
      tty=
      for arg in "$@"; do
        case "$arg" in
          -e|--eval|--eval=*|-V|--version|-H|--help)
            exec ${emacs}/bin/emacsclient "$@"
            ;;
          -t|-nw|--tty) tty=1 ;;
          -c|--create-frame) ;;
          *) args+=("$arg") ;;
        esac
      done
      ${guard}
      [ -n "''${tty-}" ] && exec ${emacs}/bin/emacsclient --tty "''${args[@]}"
      exec ${emacs}/bin/emacsclient --create-frame "''${args[@]}"
    '';
    spellDictionaries = pkgs.runCommand "nixmacs-hunspell" {} ''
      mkdir $out
      ln -s ${pkgs.hunspellDicts.en_US}/share/hunspell/en_US.{aff,dic} $out/
      printf 'SET UTF-8\nWORDCHARS \x27\n\nSFX M Y 1\nSFX M 0 \x27s .\n' > $out/nixmacs.aff
      { wc -l < ${./words.txt}; sed 's|$|/M|' ${./words.txt}; } > $out/nixmacs.dic
    '';
    # The nixmacs-splashes, the dashboard's animations: from the
    # milli-splashes gallery (MIT), shaded in Modus greys.
    modus = import ../../appearance/_modus.nix;
    nixmacsSplashes = pkgs.runCommand "nixmacs-splashes" {} (''
      mkdir $out
    '' + lib.concatMapAttrsStringSep "\n" (name: hash: ''
      ${pkgs.emacs-pgtk}/bin/emacs -Q --batch -l ${./_nixmacs-splash.el} ${pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/amansingh-afk/milli-splashes/fdc14c7908378262fc8ef1eef08e4d9d4b1367f9/splashes/${name}.lua";
        inherit hash;
      }} '${modus.bg-active}' '${modus.fg-dim}' $out/${name}.eld
    '') {
      shader = "sha256-dmCjb6AuFV4Y76qpB6i1NaeFhmiYBZ1NFvpvCUz6JtU=";
      shadertwo = "sha256-3Zm5P7Lt1sxXUpmKDjD2JksLBnsAJvRqp25AWiK/3sA=";
      lights = "sha256-F7VB4CwLVGBwTu/g23V1qpMkNsHQZthn1hPGckrYLrM=";
      spinner = "sha256-i88+zik6bQNs70oCMap0A+vNiMz0AFt39/pUXMfI/NI=";
    });
  in {
    programs.emacs = {
      enable = true;
      package = pkgs.emacs-pgtk;
      extraPackages = epkgs:
        with epkgs; [
          meow
          meow-tree-sitter
          vertico
          ultra-scroll
          orderless
          consult
          corfu
          cape
          marginalia
          embark
          embark-consult
          consult-dir
          nerd-icons
          nerd-icons-completion
          nerd-icons-corfu
          yasnippet
          yasnippet-snippets
          avy
          ace-window
          vundo
          undo-fu-session
          helpful
          jinx
          apheleia
          eldoc-box
          flyover
          treesit-fold
          envrc
          magit
          magit-todos
          dape
          diff-hl
          dashboard
          ghostel
          kkp
          dirvish
          nano-modeline
          svg-lib
          svg-tag-mode
          hl-todo
          rainbow-delimiters
          pulsar
          indent-bars
          spacious-padding
          breadcrumb
          ligature
          olivetti
          typo
          focus
          binder
          ws-butler
          devdocs
          move-text
          org
          org-appear
          org-modern
          mixed-pitch
          nano-agenda
          vertico-posframe
          org-tidy
          org-roam
          consult-org-roam
          org-roam-ui
          org-super-agenda
          nix-ts-mode
          markdown-mode
          fish-mode
          templ-ts-mode
          (treesit-grammars.with-grammars (g:
            with g; [
              tree-sitter-c
              tree-sitter-cpp
              tree-sitter-rust
              tree-sitter-python
              tree-sitter-go
              tree-sitter-gomod
              tree-sitter-templ
              tree-sitter-html
              tree-sitter-javascript
              tree-sitter-jsdoc
              tree-sitter-nix
              tree-sitter-bash
              tree-sitter-yaml
              tree-sitter-toml
              tree-sitter-json
              tree-sitter-cmake
            ]))
        ];
    };

    services.emacs = {
      enable = true;
      package = emacs;
      startWithUserSession = "graphical";
      socketActivation.enable = true;
    };

    home.packages = [
      pkgs.ghostty.terminfo
      (lib.hiPrio launcher)
      (lib.hiPrio client)
      tools
    ];

    xdg.desktopEntries = {
      emacs = {
        name = "Nixmacs";
        genericName = "Text Editor";
        exec = "${lib.getExe launcher} %F";
        icon = "emacs";
        categories = ["Development" "TextEditor"];
        mimeType = textTypes;
      };
      emacsclient = {
        name = "Nixmacs (Client)";
        exec = "${lib.getExe launcher} %F";
        noDisplay = true;
      };
      emacs-mail = {
        name = "Nixmacs (Mail)";
        exec = "${lib.getExe launcher} %u";
        noDisplay = true;
      };
      emacsclient-mail = {
        name = "Nixmacs (Mail, Client)";
        exec = "${lib.getExe launcher} %u";
        noDisplay = true;
      };
    };
    xdg.mimeApps.defaultApplications = lib.genAttrs textTypes (_: "emacs.desktop");

    xdg.dataFile = {
      "emacs/ghostel/ghostel-module.so".source = "${ghostelModule}/ghostel-module.so";
      "emacs/ghostel/ghostel-module.version".source = "${ghostelModule}/ghostel-module.version";
    };

    xdg.configFile = {
      "enchant/hunspell".source = spellDictionaries;
      "emacs/init.el" = {
        source = ./init.el;
        force = true;
      };
      "emacs/early-init.el" = {
        source = ./early-init.el;
        force = true;
      };
      "emacs/lisp" = {
        source = ./lisp;
        recursive = true;
        force = true;
      };
      "emacs/snippets" = {
        source = ./snippets;
        recursive = true;
        force = true;
      };
      "emacs/paths.el".text = ''
        ;;; paths.el -*- lexical-binding: t -*-
        (defvar nixmacs-tools-directory "${tools}/bin")
        (defvar nixmacs-config-source "/etc/nixos/modules/programs/emacs/")
        (defvar nixmacs-keybindings-file "/etc/nixos/modules/programs/emacs/org/keybindings.org")
        (defvar nixmacs-org-directory "${orgDir}/")
        (defvar nixmacs-ghostel-module-directory "${ghostelDir}/")
        (defvar nixmacs-font "${style.font}")
        (defvar nixmacs-italic-font "${style.italicFont}")
        (defvar nixmacs-unicode-font "${style.unicodeFont}")
        (defvar nixmacs-icon-font "${style.iconFont}")
        (defvar nixmacs-glass ${toString (builtins.floor (style.opacity * 100))})
        (defvar nixmacs-splash-directory "${nixmacsSplashes}")
      '';
    };

    home.activation.seedEmacsOrg = lib.hm.dag.entryAfter ["writeBoundary"] ''
      orgDir=${lib.escapeShellArg orgDir}
      if [ -z "''${DRY_RUN_CMD:-}" ]; then
        mkdir -p "$orgDir/notes" "$orgDir/files"
        [ -f "$orgDir/gtd.org" ] || install -m 0644 ${./org/gtd.org} "$orgDir/gtd.org"
      fi
    '';
  };
}
