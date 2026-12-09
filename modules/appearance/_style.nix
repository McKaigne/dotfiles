# One place for the desktop's shared look. Umbriel, the Noctalia bar and panels,
# foot, GTK and the fonts all read from here. Ignored by import-tree (leading _).
{
  # Lilex + IBM Plex typography stack:
  # - Lilex: sole code/monospace font (calt + ss01,ss02,cv01,cv02,cv09,cv11,cv13,cv15 baked in)
  # - IBM Plex Sans: primary UI & documentation prose
  # - IBM Plex Serif: editorial headings, EPUBs & dictionary
  # - IBM Plex Sans Condensed: compact chrome, status badges, line numbers & metadata
  font = "Lilex";
  sansFont = "IBM Plex Sans";
  serifFont = "IBM Plex Serif";
  condensedFont = "IBM Plex Sans Condensed";
  boldFont = "Lilex";
  italicFont = "Lilex";
  boldItalicFont = "Lilex";
  iconFont = "Symbols Nerd Font Mono";

  # Font sizes (pt for native apps, px for web engines) on a unified 96 DPI
  # baseline across both hyde and castor so pixel sizing stays consistent:
  # - 10.5pt code/terminal: exact 14px grid at 96 DPI
  # - 10pt UI chrome: compact menus/bars (13.3px at 96 DPI)
  # - 16px web body / 15px web mono / 12px min
  fontSize = 10.5;
  uiFontSize = 10;
  webFontSize = 16;
  webMonoFontSize = 15;
  webMinFontSize = 12;

  # Background translucency for the bar, panels, terminals and GTK apps. The
  # tint is Modus Vivendi Tinted's deep navy-black, so at 0.6 the wallpaper still shows as
  # a soft glow. Text and images stay opaque; the compositor blurs whatever
  # shows through.
  opacity = 0.6;

  # Frosted glass. Each pass halves the image: much past 4-5 passes the
  # wallpaper collapses into one flat color and the glass looks solid instead
  # of blurrier.
  blur = {
    passes = 4;
    radius = 8;
  };

  # Corner radius shared by windows and the bar.
  radius = 12;

  # Gap between windows; the floating bar is inset by the same amount.
  gap = 8;

  # Unfocused windows are darkened by this fraction; their transparency
  # matches the focused window's (opacity 1.0 = unchanged), so only the
  # shade tells them apart. Focus has no border or title bar.
  unfocusedDim = 0.1;
  unfocusedOpacity = 1.0;
}
