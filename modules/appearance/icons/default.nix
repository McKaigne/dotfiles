{
  # Papirus-Dark with blue folders, the closest of its folder colors to Modus
  # Vivendi's blue accent. GTK and Qt (qt.nix) both use it.
  flake.modules.homeManager."icons" = {pkgs, ...}: let
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme.override {color = "blue";};
    };
  in {
    gtk = {
      inherit iconTheme;
      gtk2 = {inherit iconTheme;};
    };
  };
}
