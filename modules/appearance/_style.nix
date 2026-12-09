# One place for the desktop's shared look. Umbriel, the Noctalia bar and panels,
# foot, GTK and the fonts all read from here. Ignored by import-tree (leading _).
{
  # Monaspace superfamily stack (Neon, Argon, Xenon share identical metrics and
  # built-in Nerd Font icons; calt texture healing + liga + ss01-ss10 are baked in):
  # - Neon: primary code, terminal & Nerd icons
  # - Argon: humanist sans-serif UI
  # - Xenon: slab-serif headings, serif & italics (comments, docstrings, prose)
  font = "Monaspace Neon NF";
  sansFont = "Monaspace Argon NF";
  serifFont = "Monaspace Xenon NF";
  italicFont = "Monaspace Xenon NF";
  iconFont = "Monaspace Neon NF";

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
