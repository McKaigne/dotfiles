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

    # Carried over from Luciole: details view at 24px icons, icon view at
    # 48px, hidden files shown, thumbnails everywhere, the Places side pane,
    # no status bar and no tab bar for a single tab. PCManFM replaces these
    # files when its preferences change; a rebuild puts these values back.
    xdg.configFile."pcmanfm/default/pcmanfm.conf" = {
      force = true;
      text = ''
        [config]
        bm_open_method=0

        [volume]
        mount_on_startup=1
        mount_removable=1
        autorun=0

        [ui]
        always_show_tabs=0
        max_tab_chars=32
        show_hidden=1
        side_pane_mode=places
        view_mode=list
        show_statusbar=0
        sort=name;ascending;
      '';
    };
    xdg.configFile."libfm/libfm.conf" = {
      force = true;
      text = ''
        [config]
        single_click=0
        use_trash=1
        confirm_del=1
        terminal=foot
        thumbnail_local=1
        thumbnail_max=65536
        quick_exec=0

        [ui]
        big_icon_size=48
        small_icon_size=24
        pane_icon_size=16
        thumbnail_size=128
        show_thumbnail=1
        shadow_hidden=1

        [places]
        places_home=1
        places_desktop=1
        places_root=1
        places_computer=0
        places_trash=1
        places_applications=0
        places_network=1
        places_unmounted=1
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
