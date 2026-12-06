{inputs, ...}: {
  flake.modules.nixos."noctalia-plymouth" = {pkgs, ...}: {
    boot.plymouth = {
      enable = true;
      theme = "noctalia";
      # Its animation on Modus Vivendi's black instead of the theme's navy.
      themePackages = [
        (inputs.noctalia-plymouth.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
          postInstall =
            (old.postInstall or "")
            + ''
              substituteInPlace $out/share/plymouth/themes/noctalia/noctalia.script \
                --replace-fail "Window.SetBackgroundTopColor(0.0275, 0.0275, 0.1333);" "Window.SetBackgroundTopColor(0, 0, 0);" \
                --replace-fail "Window.SetBackgroundBottomColor(0.0275, 0.0275, 0.1333);" "Window.SetBackgroundBottomColor(0, 0, 0);"
            '';
        }))
      ];
      font = "${pkgs.roboto-mono}/share/fonts/truetype/RobotoMono-Regular.ttf";
    };
  };
}
