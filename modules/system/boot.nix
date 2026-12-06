{
  nixos.base = {lib, ...}: let
    m = import ../appearance/_modus.nix;
    hex = m.bare;
    palette = colors: lib.concatMapStringsSep ";" hex colors;
  in {
    # Limine rather than systemd-boot, because its menu can be styled: Modus
    # Vivendi on pure black. The selected entry is drawn in reverse (white bar,
    # black text); Limine has no setting for that.
    boot.loader.limine = {
      enable = true;
      enableEditor = false;
      maxGenerations = 10;
      style = {
        wallpapers = [];
        backdrop = hex m.bg-main;
        interface = {
          branding = "NixOS";
          brandingColor = hex m.accent;
          helpColor = hex m.fg-dim;
          helpColorBright = hex m.accent;
        };
        graphicalTerminal = {
          foreground = hex m.fg-main;
          background = "00${hex m.bg-main}";
          brightForeground = hex m.fg-main;
          brightBackground = hex m.bg-dim;
          palette = palette (lib.take 8 m.ansi);
          brightPalette = palette (lib.drop 8 m.ansi);
        };
      };
    };
    boot.loader.efi.canTouchEfiVariables = true;

    boot.tmp = {
      useTmpfs = true;
      tmpfsSize = "50%";
    };

    zramSwap = {
      enable = true;
      algorithm = "zstd";
      memoryPercent = 50;
    };

    boot.kernel.sysctl = {
      "vm.swappiness" = lib.mkDefault 180;
      "vm.watermark_boost_factor" = lib.mkDefault 0;
      "vm.watermark_scale_factor" = lib.mkDefault 125;
      "vm.page-cluster" = lib.mkDefault 0;
      "fs.inotify.max_user_watches" = 1048576;
      "fs.inotify.max_user_instances" = 1024;
    };
  };
}
