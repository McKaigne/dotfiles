{
  inputs,
  config,
  ...
}: let
  flakeConfig = config;
in {
  flake.modules.nixos.luciole = {pkgs, ...}: let
    luciole = inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default;
  in {
    home-manager.sharedModules = [flakeConfig.flake.modules.homeManager.luciole];

    # Luciole is the file chooser for every portal client. Umbriel's own
    # portals.conf asks for it too, but the umbriel-portals.conf NixOS writes
    # to /etc/xdg takes precedence and has to repeat it.
    xdg.portal = {
      extraPortals = [luciole];
      config = {
        common."org.freedesktop.impl.portal.FileChooser" = ["luciole" "gtk"];
        umbriel."org.freedesktop.impl.portal.FileChooser" = ["luciole" "gtk"];
      };
    };
    # GTK only asks the portal for dialogs inside a sandbox unless told to.
    environment.sessionVariables = {
      GTK_USE_PORTAL = "1";
      GDK_DEBUG = "portals";
    };

    environment.systemPackages = with pkgs; [
      # Archives open in xarchiver, which shells out to these for each format.
      xarchiver
      zip
      unzip
      p7zip
      unrar
      gnutar
      xz
      zstd
      cliphist
      satty
      wl-mirror
    ];
  };

  flake.modules.homeManager.luciole = {pkgs, ...}: let
    style = import ../appearance/_style.nix;
    m = import ../appearance/_modus.nix;
    archives = [
      "application/zip"
      "application/x-7z-compressed"
      "application/vnd.rar"
      "application/x-rar"
      "application/x-tar"
      "application/x-compressed-tar"
      "application/x-bzip-compressed-tar"
      "application/x-xz-compressed-tar"
      "application/x-zstd-compressed-tar"
      "application/gzip"
      "application/x-bzip"
      "application/x-xz"
      "application/zstd"
    ];
    luciole = "dev.noctalia.luciole.desktop";
  in {
    imports = [inputs.luciole.homeModules.default];

    # The Settings page writes its overrides to settings.toml, which wins
    # over this file; resetting a setting there falls back to the value here.
    programs.luciole = {
      enable = true;
      settings.browser = {
        # Carried over from Thunar: details view at 24px icons (Thunar's 38%
        # zoom), icon view at 48px (75%), hidden files shown, thumbnails
        # everywhere, Name/Size/Modified at fixed widths, no status bar.
        view_mode = "list";
        list_icon_size = 24;
        grid_icon_size = 48;
        show_hidden = true;
        thumbnail_policy = "all";
        show_type_column = false;
        name_column_width = 200;
        size_column_width = 80;
        modified_column_width = 130;
        always_show_status_bar = false;
        show_sidebar = true;
        sidebar_width = 170;
        terminal_command = "foot";
        # The window is glass like the rest of the desktop.
        background_opacity = style.opacity;

        # Sort and Grid/List changes stick to the folder they were made in.
        remember_folder_views = true;

        chooser_view_mode = "list";
        chooser_list_icon_size = 24;
        chooser_grid_icon_size = 48;
        chooser_show_hidden = true;
        chooser_start_folder = "last";
      };
    };

    # Modus Vivendi. Luciole reads its palette from this one path.
    xdg.configFile."luciole/colors.toml" = {
      force = true;
      source = (pkgs.formats.toml {}).generate "luciole-colors.toml" {
        colors = {
          primary = m.accent;
          on_primary = m.on-accent;
          primary_container = m.bg-completion;
          on_primary_container = m.fg-main;
          secondary = m.accent2;
          on_secondary = m.on-accent;
          secondary_container = m.bg-active;
          on_secondary_container = m.fg-main;
          tertiary = m.accent3;
          on_tertiary = m.on-accent;
          tertiary_container = m.bg-hover;
          on_tertiary_container = m.fg-main;
          error = m.red;
          on_error = m.on-accent;
          error_container = m.bg-red-nuanced;
          on_error_container = m.red-cooler;
          surface = m.bg-main;
          on_surface = m.fg-main;
          on_surface_variant = m.fg-dim;
          surface_container_low = m.bg-dim;
          surface_container = m.bg-dim;
          surface_container_high = m.bg-inactive;
          surface_container_highest = m.bg-active;
          outline_variant = m.bg-inactive;
          shadow = m.bg-main;
          scrim = m.bg-main;
          hover = m.bg-hover;
          on_hover = m.fg-main;
        };
      };
    };

    xdg.dataFile."luciole/scripts/Open in Emacs".source = pkgs.writeShellScript "luciole-open-in-emacs" ''
      exec emacs "$@"
    '';

    xdg.mimeApps = {
      enable = true;
      defaultApplications =
        {
          "inode/directory" = luciole;
          "application/x-directory" = luciole;
          "inode/mount-point" = luciole;
          "x-scheme-handler/file" = luciole;
          "x-scheme-handler/trash" = luciole;

          "text/html" = "librewolf.desktop";
          "x-scheme-handler/http" = "librewolf.desktop";
          "x-scheme-handler/https" = "librewolf.desktop";

          "application/pdf" = "org.pwmt.zathura.desktop";

          "image/png" = "imv.desktop";
          "image/jpeg" = "imv.desktop";
          "image/webp" = "imv.desktop";
          "image/gif" = "imv.desktop";
          "image/svg+xml" = "imv.desktop";

          "video/mp4" = "mpv.desktop";
          "video/x-matroska" = "mpv.desktop";
          "video/webm" = "mpv.desktop";
          "video/quicktime" = "mpv.desktop";

          "audio/mpeg" = "mpv.desktop";
          "audio/flac" = "mpv.desktop";
          "audio/ogg" = "mpv.desktop";
        }
        // builtins.listToAttrs (map (t: {
            name = t;
            value = "xarchiver.desktop";
          })
          archives);
    };
  };
}
