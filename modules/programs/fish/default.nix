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
      pager_color_selected_background = "--background=${m.bare m.accent}";
      pager_color_selected_completion = m.bare m.on-accent;
      pager_color_selected_description = m.bare m.on-accent;
      pager_color_selected_prefix = "${m.bare m.on-accent} --bold";
    });

  in {
    programs.fish = {
      enable = true;
      # A function, so `cl` stays `cl` on the command line (no expansion).
      shellAliases.cl = "claude";
      interactiveShellInit =
        (builtins.readFile ./data/config.fish)
        + ''

          # Noctalia's old fzf template appended its colours to a universal
          # FZF_DEFAULT_OPTS on every theme change; fzf now reads them from a file.
          set -qU FZF_DEFAULT_OPTS; and set -Ue FZF_DEFAULT_OPTS

          # Command-line highlighting in Modus's code colours, as in Emacs:
          # commands violet, arguments white, strings blue, comments grey.
          ${fishColours}

          # Tide's settings, left behind as universal variables.
          if set -qU __nixos_tide_vars_hash
            set -Ue (set -Un | string match -r '^_?_?(nixos_)?tide_.*')
          end
        '';
      functions.fish_user_key_bindings.body = builtins.readFile ./data/fish_user_key_bindings.fish;
    };

    # Starship's Gruvbox Rainbow preset in Modus colours: the three accents
    # (black text), then greys (white text) for runtimes, envs and the clock.
    # The preset's own palette is dropped, its grey segments read color_fg1
    # instead of color_fg0, and NixOS gets its own logo.
    programs.starship = {
      enable = true;
      enableTransience = true;
      settings =
        builtins.fromTOML (builtins.readFile ./data/gruvbox-rainbow.toml)
        // {
          palette = "modus_vivendi";
          palettes.modus_vivendi = {
            color_fg0 = m.on-accent;
            color_fg1 = m.fg-main;
            color_orange = m.accent;
            color_yellow = m.accent2;
            color_aqua = m.accent3;
            color_blue = m.bg-active;
            color_bg3 = m.bg-inactive;
            color_bg1 = m.bg-dim;
            color_green = m.green;
            color_red = m.red;
            color_purple = m.magenta-cooler;
          };
        };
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
