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
    m = import ../../appearance/_modus.nix;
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

    # Modus Vivendi: segments sit on the glass with no blocks or caps, and each
    # named color becomes Modus's own terminal hue (bright = warmer/cooler).
    hex = c: m.bare c;
    named = {
      black = m.fg-dim; brblack = m.fg-dim;
      red = m.red; brred = m.red-warmer;
      green = m.green; brgreen = m.green-cooler;
      yellow = m.yellow; bryellow = m.yellow-warmer;
      blue = m.blue; brblue = m.blue-warmer;
      magenta = m.magenta; brmagenta = m.magenta-cooler;
      cyan = m.cyan; brcyan = m.cyan-cooler;
      white = m.fg-main; brwhite = m.fg-main;
    };
    modusOverrides = {
      tide_left_prompt_prefix = "";
      tide_left_prompt_suffix = "";
      tide_right_prompt_prefix = "";
      tide_right_prompt_suffix = "";
      tide_character_color = hex m.accent;
      tide_character_color_failure = hex m.red;
      tide_prompt_color_frame_and_connection = hex m.border;
      tide_git_color_branch = hex m.green;
      tide_git_color_staged = hex m.yellow;
      tide_git_color_conflicted = hex m.red;
      tide_git_color_operation = hex m.red;
      tide_git_color_stash = hex m.green;
      tide_git_color_upstream = hex m.green;
    };
    isGlyph = name: lib.hasInfix "_separator_" name && !(lib.hasPrefix "tide_prompt_color" name);
    modusValue = item:
      if modusOverrides ? ${item.name}
      then modusOverrides.${item.name}
      else if lib.hasInfix "_bg_color" item.name
      then "normal"
      else if lib.hasInfix "_color" item.name && !(isGlyph item.name) && named ? ${item.value}
      then hex named.${item.value}
      else item.value;
    modusItem = item: item // {value = modusValue item;};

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
