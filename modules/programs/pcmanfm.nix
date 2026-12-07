{config, ...}: let
  flakeConfig = config;
in {
  flake.modules.nixos.pcmanfm = {pkgs, ...}: {
    home-manager.sharedModules = [flakeConfig.flake.modules.homeManager.pcmanfm];

    # File dialogs come from the GTK portal. Umbriel's own portals.conf names
    # a chooser too, so the umbriel-portals.conf NixOS writes repeats gtk.
    xdg.portal.config = {
      common."org.freedesktop.impl.portal.FileChooser" = ["gtk"];
      umbriel."org.freedesktop.impl.portal.FileChooser" = ["gtk"];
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
      libfm
      lxmenu-data
      shared-mime-info
    ];
  };

  flake.modules.homeManager.pcmanfm = {pkgs, ...}: let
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
    pcmanfm = "pcmanfm.desktop";
  in {
    home.packages = [pkgs.pcmanfm];

    # As PCManFM was set up before Thunar: directory tree, icon view (1.4
    # has no "detailed" mode, so it falls back to icons), hidden files shown,
    # no status bar and no tab bar for a single tab.
    # libfm.conf is left to PCManFM's own preferences.
    xdg.configFile."pcmanfm/default/pcmanfm.conf" = {
      force = true;
      text = ''
        [config]
        bm_open_method=0
        terminal=foot

        [volume]
        mount_on_removable=1
        mount_removable=1
        autorun=1

        [ui]
        always_show_tabs=0
        max_tab_chars=32
        win_width=900
        win_height=600
        splitter_pos=180
        side_pane_mode=dirtree
        view_mode=detailed
        show_hidden=1
        show_statusbar=0
        sort_type=0
        sort_by=0
      '';
    };

    xdg.dataFile."file-manager/actions/open-in-emacs.desktop".text = ''
      [Desktop Entry]
      Type=Action
      Name=Open in Emacs
      Icon=emacs
      Profiles=files;

      [X-Action-Profile files]
      MimeTypes=all/allfiles;
      Exec=emacs %F
    '';

    xdg.mimeApps = {
      enable = true;
      defaultApplications =
        {
          "inode/directory" = pcmanfm;
          "application/x-directory" = pcmanfm;
          "inode/mount-point" = pcmanfm;
          "x-scheme-handler/file" = pcmanfm;
          "x-scheme-handler/trash" = pcmanfm;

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
