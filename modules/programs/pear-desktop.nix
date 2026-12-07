{
  flake.modules.homeManager.pear-desktop = {
    config,
    lib,
    pkgs,
    ...
  }: let
    m = import ../appearance/_modus.nix;
    # The app still keeps its settings under its old name.
    configDir = "${config.xdg.configHome}/YouTube Music";
    theme = "${configDir}/modus-vivendi.css";
    style = import ../appearance/_style.nix;
    options = {
      themes = [theme];
      hideMenu = true; # Alt shows the menu bar
      hideMenuWarned = true;
      autoUpdates = false; # Nix updates it
      removeUpgradeButton = true;
    };
    plugins = {
      shortcuts = {}; # MPRIS, so media keys and Noctalia's media widget work
      do-not-track = {}; # also the ad blocker
      sponsorblock = {};
      synced-lyrics = {};
      precise-volume = {};
      exponential-volume = {};
      downloader = {};
      discord = {};
      equalizer = {};
      audio-compressor = {};
      scrobbler = {};
      compact-sidebar = {};
      blur-nav-bar = {};
      # The desktop's glass: Modus black at the shared opacity.
      transparent-player.opacity = style.opacity;
    };
    filter = lib.concatStringsSep " | " (
      lib.mapAttrsToList (name: value: ".options[${builtins.toJSON name}] = ${builtins.toJSON value}") options
      ++ lib.mapAttrsToList (name: value: ''
        .plugins[${builtins.toJSON name}] = ((.plugins[${builtins.toJSON name}] // {}) + ${builtins.toJSON (value // {enabled = true;})})'')
      plugins
    );
  in {
    home.packages = [pkgs.pear-desktop];

    # Modus Vivendi over YouTube Music's own color variables.
    xdg.configFile."YouTube Music/modus-vivendi.css".text = ''
      :root {
        --ytmd-transparent-player-transparency-color: ${m.bg-main};
      }

      html, ytmusic-app {
        --ytmusic-background: ${m.bg-main};
        --ytmusic-nav-bar: ${m.bg-main};
        --ytmusic-general-background-a: ${m.bg-dim};
        --ytmusic-general-background-c: ${m.bg-main};
        --ytmusic-detail-header: ${m.bg-main};
        --ytmusic-player-page-background: ${m.bg-main};
        --ytmusic-footer-background: ${m.bg-dim};
        --ytmusic-alert-with-actions-background: ${m.bg-dim};
        --ytmusic-multiselect-form-footer-background: ${m.bg-dim};
        --ytmusic-brand-background-solid: ${m.bg-dim};
        --ytmusic-static-brand-black: ${m.bg-dim};
        --ytmusic-player-bar-background: ${m.bg-dim};
        --ytmusic-search-background: ${m.bg-dim};
        --ytmusic-menu-popup-background: ${m.bg-dim};
        --ytmusic-dropdown-background: ${m.bg-inactive};
        --ytmusic-dropdown-item-hover-background: ${m.bg-active};
        --ytmusic-dialog-background-color: ${m.bg-inactive};
        --ytmusic-color-black1: ${m.bg-dim};
        --ytmusic-color-black2: ${m.bg-dim};
        --ytmusic-color-black4: ${m.bg-main};
        --ytmusic-text-primary: ${m.fg-main};
        --ytmusic-text-secondary: ${m.fg-dim};
        --ytmusic-text-disabled: ${m.border};
        --ytmusic-call-to-action: ${m.accent};
        --ytmusic-brand-link-text: ${m.accent};
        --ytmusic-color-lightblue: ${m.accent};
        --ytmusic-static-brand-red: ${m.accent};
        --ytmusic-color-youtubered: ${m.accent};
      }

      #progress-bar, #sliderBar, #volume-slider, #expand-volume-slider {
        --paper-slider-active-color: ${m.accent} !important;
        --paper-slider-knob-color: ${m.accent} !important;
        --paper-slider-knob-start-color: ${m.accent} !important;
        --paper-slider-knob-start-border-color: ${m.accent} !important;
      }

      ::selection {
        background: ${m.bg-region};
        color: ${m.fg-main};
      }
    '';

    # The app rewrites config.json itself, so set only these keys on every
    # activation and keep whatever else was changed from its menus.
    home.activation.pearDesktopSettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
      settings=${lib.escapeShellArg "${configDir}/config.json"}
      if [ -n "''${DRY_RUN_CMD:-}" ]; then
        echo "Would merge Pear Desktop settings"
      elif ${pkgs.procps}/bin/pgrep -u "$USER" -f '/pear-desktop' > /dev/null; then
        echo "warning: Pear Desktop is running; quit it and activate again to update its settings" >&2
      else
        ${pkgs.coreutils}/bin/mkdir -p "$(dirname "$settings")"
        temporary="$(${pkgs.coreutils}/bin/mktemp "$settings.XXXXXX")"
        trap '${pkgs.coreutils}/bin/rm -f "$temporary"' EXIT
        if [ -f "$settings" ]; then
          ${pkgs.jq}/bin/jq ${lib.escapeShellArg filter} "$settings" > "$temporary"
        else
          ${pkgs.jq}/bin/jq -n ${lib.escapeShellArg filter} > "$temporary"
        fi
        if [ -f "$settings" ] && ${pkgs.diffutils}/bin/cmp -s "$settings" "$temporary"; then
          ${pkgs.coreutils}/bin/rm -f "$temporary"
        else
          ${pkgs.coreutils}/bin/mv "$temporary" "$settings"
        fi
        trap - EXIT
      fi
    '';
  };
}
