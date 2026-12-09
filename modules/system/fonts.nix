let
  style = import ../appearance/_style.nix;
in {
  nixos.base = {pkgs, ...}: {
    fonts.packages = with pkgs; [
      jetbrains-mono
      nerd-fonts.jetbrains-mono
      noto-fonts
      noto-fonts-color-emoji
      noto-fonts-cjk-sans
      roboto-mono
      nerd-fonts.roboto-mono
      # Emacs Org prose (NANO writer): Roboto Slab body, Roboto headings.
      roboto
      roboto-slab
      inconsolata
      maple-mono.truetype
    ];

    # Roboto Mono for sans, serif and monospace, so apps without their own font follow it.
    fonts.fontconfig.defaultFonts = {
      sansSerif = [style.font style.iconFont "Noto Sans"];
      serif = [style.font style.iconFont "Noto Serif"];
      monospace = [style.font style.iconFont];
      emoji = ["Noto Color Emoji"];
    };
  };
}
