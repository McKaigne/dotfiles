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

    # Segment backgrounds a step darker than terminal black, to sit on the glass.
    modusItem = item:
      if builtins.elem item.name tideIcons
      then item // {value = accentIcon item.value;}
      else if tideAccents ? ${item.name}
      then item // {value = m.bare tideAccents.${item.name};}
      else if lib.hasInfix "_bg_color" item.name && item.value == "black"
      then item // {value = m.bare m.bg-dim;}
      else if lib.hasInfix "_color" item.name && tideBright ? ${item.value}
      then item // {value = m.bare tideBright.${item.value};}
      else if lib.hasInfix "_color" item.name && modus ? ${item.value}
      then item // {value = modus.${item.value};}
      else item;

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
