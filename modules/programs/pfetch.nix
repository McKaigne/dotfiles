{
  flake.modules.homeManager."pfetch" = {pkgs, ...}: {
    home.packages = [pkgs.pfetch-rs];
  };
}
