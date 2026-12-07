# Modus Vivendi, the one color theme for the whole desktop: the same values as
# Emacs's built-in modus-vivendi (modus-themes 5), so every app matches Emacs.
# Ignored by import-tree (leading _).
let
  hexDigits = {
    "0" = 0; "1" = 1; "2" = 2; "3" = 3; "4" = 4; "5" = 5; "6" = 6; "7" = 7;
    "8" = 8; "9" = 9; "a" = 10; "b" = 11; "c" = 12; "d" = 13; "e" = 14; "f" = 15;
  };
  byte = s: i: hexDigits.${builtins.substring i 1 s} * 16 + hexDigits.${builtins.substring (i + 1) 1 s};
in rec {
  bg-main = "#000000";
  bg-dim = "#1e1e1e";
  bg-inactive = "#303030";
  bg-active = "#535353";
  border = "#646464";
  fg-main = "#ffffff";
  fg-dim = "#989898";
  fg-alt = "#c6daff";

  bg-region = "#5a5a5a";
  bg-completion = "#2f447f";
  bg-hover = "#45605e";

  red = "#ff5f59";
  green = "#44bc44";
  yellow = "#d0bc00";
  blue = "#2fafff";
  magenta = "#feacd0";
  cyan = "#00d3d0";

  red-warmer = "#ff6b55";
  green-warmer = "#70b900";
  yellow-warmer = "#fec43f";
  blue-warmer = "#79a8ff";
  magenta-warmer = "#f78fe7";
  cyan-warmer = "#4ae2f0";

  red-cooler = "#ff7f86";
  green-cooler = "#00c06f";
  yellow-cooler = "#dfaf7a";
  blue-cooler = "#00bcff";
  magenta-cooler = "#b6a0ff";
  cyan-cooler = "#6ae4b9";

  red-intense = "#ff5f5f";
  green-intense = "#44df44";
  yellow-intense = "#efef00";
  blue-intense = "#338fff";
  magenta-intense = "#ff66ff";
  cyan-intense = "#00eff0";

  bg-red-intense = "#9d1f1f";
  bg-blue-intense = "#1640b0";
  bg-blue-subtle = "#242679";
  bg-red-nuanced = "#3a0c14";

  cyan-faint = "#9ac8e0";
  yellow-faint = "#d2b580";
  bg-added = "#00381f";
  fg-added = "#a0e0a0";
  bg-removed = "#4f1119";
  fg-removed = "#ffbfbf";
  bg-changed = "#363300";
  fg-changed = "#efef80";

  # Code colors, as modus-vivendi assigns them in Emacs.
  syntax = {
    keyword = magenta-cooler;
    string = blue-warmer;
    comment = fg-dim;
    docstring = cyan-faint;
    fnname = magenta;
    type = cyan-cooler;
    constant = blue-cooler;
    variable = cyan;
    builtin = magenta-warmer;
    preprocessor = red-cooler;
    property = cyan;
    regexp = green-cooler;
    identifier = yellow-faint;
  };

  # The three accents picked for the desktop: links and focus, a second
  # accent, and a third.
  accent = magenta-cooler;
  accent2 = blue-warmer;
  accent3 = cyan-cooler;
  on-accent = bg-main;

  # The 16 terminal colors: Modus's base hues, then its intense ones.
  ansi = [
    bg-inactive red green yellow blue magenta cyan fg-dim
    border red-intense green-intense yellow-intense blue-intense magenta-intense cyan-intense fg-main
  ];

  # "#79a8ff" -> "79a8ff"
  bare = c: builtins.substring 1 6 c;
  # "#79a8ff" -> "121,168,255"
  rgb = c: "${toString (byte c 1)},${toString (byte c 3)},${toString (byte c 5)}";
  # "#79a8ff" 0.8 -> "rgba(121, 168, 255, 0.8)"
  rgba = c: a: "rgba(${toString (byte c 1)}, ${toString (byte c 3)}, ${toString (byte c 5)}, ${toString a})";

  # Modus Operandi, the light twin, for Noctalia's light mode only.
  operandi = rec {
    bg-main = "#ffffff";
    bg-dim = "#f2f2f2";
    bg-inactive = "#e0e0e0";
    bg-active = "#c4c4c4";
    border = "#9f9f9f";
    fg-main = "#000000";
    fg-dim = "#595959";
    bg-region = "#bdbdbd";
    red = "#a60000";
    green = "#006800";
    yellow = "#6f5500";
    blue = "#0031a9";
    magenta = "#721045";
    cyan = "#005e8b";
    blue-warmer = "#3548cf";
    magenta-cooler = "#531ab6";
    cyan-cooler = "#005f5f";
    red-intense = "#d00000";
    green-intense = "#008900";
    yellow-intense = "#808000";
    blue-intense = "#0000ff";
    magenta-intense = "#dd22dd";
    cyan-intense = "#008899";
    accent = blue-warmer;
    accent2 = magenta-cooler;
    accent3 = cyan-cooler;
    on-accent = bg-main;
    ansi = [
      bg-inactive red green yellow blue magenta cyan fg-dim
      border red-intense green-intense yellow-intense blue-intense magenta-intense cyan-intense fg-main
    ];
  };
}
