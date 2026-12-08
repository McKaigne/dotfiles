{inputs, ...}: {
  flake.modules.nixos."miku-plymouth" = {pkgs, ...}: {
    # Thang1191's MikuPlymouth: ten animation clips (art by @x_cast_x),
    # shuffled every boot. Each clip adds about 4 MB to the initrd.
    nixpkgs.overlays = [inputs.miku-plymouth.overlays.default];
    boot.plymouth = {
      enable = true;
      theme = "MikuPlymouth";
      themePackages = [pkgs.mikuPlymouth];
    };

    # Quiet boot: only the splash, no kernel or systemd status lines (systemd
    # still prints a unit that fails or hangs).
    boot.consoleLogLevel = 3;
    boot.initrd.verbose = false;
    boot.kernelParams = [
      "quiet"
      "udev.log_level=3"
      "rd.udev.log_level=3"
      "systemd.show_status=auto"
      "rd.systemd.show_status=auto"
    ];
  };
}
