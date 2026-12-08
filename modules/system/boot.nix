{inputs, ...}: {
  nixos.base = {
    lib,
    pkgs,
    ...
  }: {
    # GRUB for Thang1191's Miku Dating Sim theme: each entry is one
    # full-screen picture chosen by its class, so NixOS (class nixos) gets the
    # theme's Linux art and a Windows found by os-prober gets the Windows art.
    # Other entries, such as the generations submenu, draw black.
    boot.loader.grub = {
      enable = true;
      efiSupport = true;
      device = "nodev";
      useOSProber = true;
      configurationLimit = 10;
      gfxmodeEfi = "1920x1080";
      theme = pkgs.runCommand "miku-dating-sim-grub" {} ''
        cp -r ${inputs.miku-grub}/Miku-Dating-Sim $out
        chmod -R u+w $out
        cp $out/icons/arch.png $out/icons/nixos.png
      '';
    };
    boot.loader.efi.canTouchEfiVariables = lib.mkDefault true;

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
