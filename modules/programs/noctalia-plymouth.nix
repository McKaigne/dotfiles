{
  flake.modules.nixos."noctalia-plymouth" = {pkgs, ...}: let
    m = import ../appearance/_modus.nix;
    font = "${pkgs.roboto-mono}/share/fonts/truetype/RobotoMono-Regular.ttf";

    # Modus boot splash: three dots in the desktop's accents pulsing in turn on
    # black, and a plain password prompt when a disk asks for one.
    modusTheme = pkgs.runCommand "plymouth-theme-modus" {nativeBuildInputs = [pkgs.imagemagick];} ''
      dir=$out/share/plymouth/themes/modus
      mkdir -p $dir
      dot() {
        magick -size 48x48 xc:none -fill "$2" -draw "circle 24,24 24,4" -resize 12x12 "$dir/$1.png"
      }
      dot dot-0 '${m.accent}'
      dot dot-1 '${m.accent2}'
      dot dot-2 '${m.accent3}'
      dot bullet '${m.fg-main}'

      cat > $dir/modus.plymouth <<EOF
      [Plymouth Theme]
      Name=Modus
      Description=Three Modus Vivendi dots on black
      ModuleName=script

      [script]
      ImageDir=$dir
      ScriptFile=$dir/modus.script
      EOF

      cat > $dir/modus.script <<'EOF'
      Window.SetBackgroundTopColor(0, 0, 0);
      Window.SetBackgroundBottomColor(0, 0, 0);

      cx = Window.GetX() + Window.GetWidth() / 2;
      cy = Window.GetY() + Window.GetHeight() / 2;
      gap = 28;

      for (i = 0; i < 3; i++) {
        dot[i] = Sprite(Image("dot-" + i + ".png"));
        dot[i].SetPosition(cx + (i - 1) * gap - 6, cy - 6, 1);
      }

      tick = 0;
      fun refresh_callback() {
        tick++;
        for (i = 0; i < 3; i++) {
          wave = Math.Sin(tick / 12 - i * 0.9);
          dot[i].SetOpacity(0.2 + 0.8 * (wave + 1) / 2);
        }
      }
      Plymouth.SetRefreshFunction(refresh_callback);

      bullet_image = Image("bullet.png");
      fun password_callback(prompt, count) {
        prompt_sprite = Sprite(Image.Text(prompt, 0.5961, 0.5961, 0.5961, 1, "Roboto Mono 12"));
        prompt_sprite.SetPosition(cx - prompt_sprite.GetImage().GetWidth() / 2, cy + 40, 1);
        for (i = 0; bullets[i] || i < count; i++) {
          if (i < count) {
            if (!bullets[i]) bullets[i] = Sprite(bullet_image);
            bullets[i].SetPosition(cx - count * 10 + i * 20 + 4, cy + 72, 1);
            bullets[i].SetOpacity(1);
          } else {
            bullets[i].SetOpacity(0);
          }
        }
      }
      Plymouth.SetDisplayPasswordFunction(password_callback);

      fun normal_callback() {
        prompt_sprite = NULL;
        for (i = 0; bullets[i]; i++) bullets[i].SetOpacity(0);
      }
      Plymouth.SetDisplayNormalFunction(normal_callback);
      EOF
    '';
  in {
    boot.plymouth = {
      enable = true;
      theme = "modus";
      themePackages = [modusTheme];
      inherit font;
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
