# One place for the desktop's shared look. Umbriel, the Noctalia bar and panels,
# foot, GTK and the fonts all read from here. Ignored by import-tree (leading _).
{
  # Monaspace 4-voice stack (Neon, Xenon, Radon, Krypton share identical metrics
  # and built-in Nerd Font icons; calt texture healing + liga + ss01-ss10 baked in):
  # - Neon: normal (code, UI/display, terminal & Nerd icons)
  # - Xenon: bold (plus slab-serif headings)
  # - Radon: italic (comments, docstrings, handwriting italic)
  # - Krypton: bold-italic
  font = "Monaspace Neon NF";
  sansFont = "Monaspace Neon NF";
  serifFont = "Monaspace Xenon NF";
  boldFont = "Monaspace Xenon NF";
  italicFont = "Monaspace Radon NF";
  boldItalicFont = "Monaspace Krypton NF";
  iconFont = "Monaspace Neon NF";

  # Font sizes (pt for native apps, px for web engines), matched to visual
  # angles across hyde (31.5" 1080p @ 70cm, 96 DPI) and castor (15.6" 1080p @ 50cm, 141 DPI):
  # - 10.5pt code/terminal: exact 14px grid on hyde, ~12.8-13.1' x-height (above 12' CPS)
  # - 10pt UI chrome: compact menus/bars (~12.2-12.4' x-height, >16' ISO cap-height)
  # - 16px web body / 15px web mono / 12px min: matches ISO ~21' sustained reading optimum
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
