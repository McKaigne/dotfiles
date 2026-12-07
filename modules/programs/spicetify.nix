{inputs, ...}: {
  flake.modules.homeManager.spicetify = {pkgs, ...}: let
    m = import ../appearance/_modus.nix;
    spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  in {
    imports = [inputs.spicetify-nix.homeManagerModules.spicetify];

    # Spotify with the Comfy theme in Modus Vivendi: greys and white for
    # everything that stands out, red only for hearts and errors.
    programs.spicetify = {
      enable = true;
      theme = spicePkgs.themes.comfy;
      customColorScheme = builtins.mapAttrs (_: m.bare) {
        text = m.fg-main;
        subtext = m.fg-dim;
        main = m.bg-main;
        main-elevated = m.bg-dim;
        main-transition = m.bg-main;
        highlight = m.bg-inactive;
        highlight-elevated = m.bg-active;
        sidebar = m.bg-dim;
        player = m.bg-dim;
        card = m.bg-dim;
        shadow = m.bg-main;
        selected-row = m.fg-main;
        button = m.fg-main;
        button-active = m.fg-dim;
        button-disabled = m.border;
        tab-active = m.bg-inactive;
        notification = m.bg-active;
        notification-error = m.red;
        misc = m.border;
        play-button = m.fg-main;
        play-button-active = m.fg-dim;
        progress-fg = m.fg-main;
        progress-bg = m.bg-active;
        heart = m.red;
        pagelink-active = m.fg-main;
        radio-btn-active = m.fg-main;
      };
      enabledExtensions = with spicePkgs.extensions; [
        adblockify
        beautifulLyrics
        fullAppDisplay
        hidePodcasts
        shuffle # shuffle+
      ];
    };
  };
}
