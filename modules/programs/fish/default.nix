{config, ...}: let
  flakeConfig = config;
in {
  flake.modules.nixos.fish = {
    config,
    lib,
    pkgs,
    ...
  }: {
    home-manager.sharedModules = [flakeConfig.flake.modules.homeManager.fish];
    programs.fish.enable = true;
    # NixOS's default l/ll/ls aliases hide the real command in history; fish's
    # own ls and ll functions stand in for them.
    environment.shellAliases = lib.mkForce {};
    users.users.${config.workstation.username}.shell = pkgs.fish;
  };
  flake.modules.homeManager."fish" = {
    pkgs,
    lib,
    config,
    ...
  }: let
    tideVarsRaw = builtins.readFile ./data/fish_variables;

    setuvarLines = lib.filter (l: lib.hasPrefix "SETUVAR " l) (lib.splitString "\n" tideVarsRaw);

    splitSetuvar = line: let
      rest = lib.removePrefix "SETUVAR " line;
      parts = lib.splitString ":" rest;
      name = builtins.head parts;
      value = lib.concatStringsSep ":" (lib.drop 1 parts);
    in {inherit name value;};

    # Tide rebuilds these from tide_*_prompt_items on startup.
    skipVars = [
      "_tide_left_items"
      "_tide_right_items"
    ];

    # \x1e-separated values must become fish lists, not a single string.
    listVars = [
      "tide_left_prompt_items"
      "tide_right_prompt_items"
      "tide_docker_default_contexts"
      "tide_pwd_markers"
    ];

    # Ly-sec's named colours, set as the exact Modus terminal hues.
    m = import ../../appearance/_modus.nix;
    names = ["black" "red" "green" "yellow" "blue" "magenta" "cyan" "white"];
    modus = lib.listToAttrs (lib.imap0 (i: c: {
        name = (lib.optionalString (i >= 8) "br") + builtins.elemAt names (lib.mod i 8);
        value = m.bare c;
      })
      m.ansi);
    # The path and prompt character in the desktop accents.
    tideAccents = {
      tide_pwd_color_anchors = m.accent;
      tide_pwd_color_dirs = m.fg-dim;
      tide_pwd_color_truncated_dirs = m.border;
      tide_character_color = m.accent;
      tide_character_color_failure = m.red;
      tide_git_color_untracked = m.accent2;
      tide_nix_shell_color = m.accent2;
    };
    # The path icons in the main accent; Tide draws them in the folder colour.
    rgb = c: let h = m.bare c; in lib.concatMapStringsSep ";" (i: toString (lib.fromHexString (builtins.substring i 2 h))) [0 2 4];
    tideIcons = ["tide_pwd_icon" "tide_pwd_icon_home" "tide_pwd_icon_unwritable"];
    accentIcon = icon: "\\e[38;2;${rgb m.accent}m${icon}\\e[38;2;${rgb m.fg-dim}m";
    # Tide's bright colours as Modus's normal hues, not the terminal's intense ones.
    tideBright = {
      brred = m.red;
      brgreen = m.green;
      bryellow = m.yellow-warmer;
      brblue = m.blue-warmer;
      brmagenta = m.magenta-cooler;
      brcyan = m.cyan;
      brwhite = m.fg-main;
      brblack = m.border;
    };

    # No segment backgrounds: plain coloured text on the terminal's glass,
    # Tide's long grey slash between segments instead of powerline arrows,
    # and no end caps.
    tidePlain = {
      tide_left_prompt_separator_diff_color = "╱";
      tide_left_prompt_separator_same_color = "╱";
      tide_right_prompt_separator_diff_color = "╱";
      tide_right_prompt_separator_same_color = "╱";
      tide_left_prompt_prefix = "";
      tide_left_prompt_suffix = " ";
      tide_right_prompt_prefix = " ";
      tide_right_prompt_suffix = "";
    };

    modusItem = item:
      if builtins.elem item.name tideIcons
      then item // {value = accentIcon item.value;}
      else if tideAccents ? ${item.name}
      then item // {value = m.bare tideAccents.${item.name};}
      else if tidePlain ? ${item.name}
      then item // {value = tidePlain.${item.name};}
      else if lib.hasInfix "_bg_color" item.name
      then item // {value = "normal";}
      else if lib.hasInfix "_color" item.name && tideBright ? ${item.value}
      then item // {value = m.bare tideBright.${item.value};}
      else if lib.hasInfix "_color" item.name && modus ? ${item.value}
      then item // {value = modus.${item.value};}
      else item;

    fishColours = lib.concatStringsSep "\n" (lib.mapAttrsToList (name: value: "set -g fish_${name} ${value}") {
      color_normal = m.bare m.fg-main;
      color_command = m.bare m.accent;
      color_keyword = m.bare m.magenta-cooler;
      color_param = m.bare m.fg-main;
      color_option = m.bare m.fg-main;
      color_quote = m.bare m.blue-warmer;
      color_redirection = m.bare m.magenta-warmer;
      color_end = m.bare m.magenta-warmer;
      color_operator = m.bare m.magenta-warmer;
      color_escape = m.bare m.magenta-warmer;
      color_comment = m.bare m.fg-dim;
      color_autosuggestion = m.bare m.fg-dim;
      color_error = m.bare m.red;
      color_valid_path = "--underline";
      color_cancel = "-r";
      color_search_match = "--background=${m.bare m.bg-active}";
      color_selection = "--background=${m.bare m.bg-region}";
      color_history_current = "--bold";
      color_cwd = m.bare m.accent;
      color_cwd_root = m.bare m.red;
      color_user = m.bare m.fg-main;
      color_host = m.bare m.fg-main;
      color_host_remote = m.bare m.yellow-warmer;
      color_status = m.bare m.red;
      pager_color_prefix = "${m.bare m.accent} --bold";
      pager_color_completion = m.bare m.fg-main;
      pager_color_description = "${m.bare m.fg-dim} --italics";
      pager_color_progress = "${m.bare m.fg-main} --background=${m.bare m.bg-active}";
      pager_color_selected_background = "--background=${m.bare m.bg-active}";
    });

    fishSingleQuote = s: "'${lib.replaceStrings ["'"] ["'\\''"] s}'";

    setUniversalVar = item:
      if builtins.elem item.name skipVars
      then ""
      else if builtins.elem item.name listVars
      then "set -U ${item.name} (string split \\x1e -- (printf '%b' ${fishSingleQuote item.value}))"
      else if lib.hasInfix "\\" item.value
      then "set -U ${item.name} (printf '%b' ${fishSingleQuote item.value})"
      else "set -U ${item.name} ${fishSingleQuote item.value}";

    tideVarInit = lib.concatStringsSep "\n" (
      lib.filter (s: s != "") (map (l: setUniversalVar (modusItem (splitSetuvar l))) setuvarLines)
    );
    tideVarsHash = builtins.hashString "sha256" tideVarInit;
  in {
    programs.fish = {
      enable = true;
      # A function, so `cl` stays `cl` on the command line (no expansion).
      shellAliases.cl = "claude";
      plugins = [
        {
          name = "tide";
          src = pkgs.fishPlugins.tide.src;
        }
      ];
      interactiveShellInit =
        (builtins.readFile ./data/config.fish)
        + ''

          # Noctalia's old fzf template appended its colours to a universal
          # FZF_DEFAULT_OPTS on every theme change; fzf now reads them from a file.
          set -qU FZF_DEFAULT_OPTS; and set -Ue FZF_DEFAULT_OPTS

          # Command-line highlighting in Modus's code colours, as in Emacs:
          # commands violet, arguments white, strings blue, comments grey.
          ${fishColours}

          if status is-interactive; and test "$__nixos_tide_vars_hash" != "${tideVarsHash}"
            set -U __nixos_tide_vars_hash ${tideVarsHash}
            ${tideVarInit}
          end
        '';
      functions.fish_user_key_bindings.body = builtins.readFile ./data/fish_user_key_bindings.fish;
    };

    # fish_variables must be writable; a nix-store symlink breaks universal var updates
    home.activation.removeManagedFishVariables = lib.hm.dag.entryAfter ["writeBoundary"] ''
      fish_vars="${config.home.homeDirectory}/.config/fish/fish_variables"
      if [ -L "$fish_vars" ] && readlink "$fish_vars" | grep -q '^/nix/store/'; then
        $DRY_RUN_CMD rm -f "$fish_vars"
      fi
    '';

    home.activation.retireNoctaliaCompletion = lib.hm.dag.entryAfter ["linkGeneration"] ''
      completion="${config.xdg.configHome}/fish/completions/noctalia.fish"
      marker="${config.xdg.stateHome}/nixos/noctalia-completion-v1"
      if [ ! -e "$marker" ]; then
        run mkdir -p "$(dirname "$marker")"
        if [ -f "$completion" ]; then
          if [ ! -e "$marker.fish" ]; then
            run cp "$completion" "$marker.fish"
          fi
          run rm -f "$completion"
        fi
        run touch "$marker"
      fi
    '';
  };
}
