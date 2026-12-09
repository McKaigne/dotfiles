{
  flake.modules.homeManager.development = {pkgs, ...}: {
    home.packages = with pkgs; [
      (python3.withPackages (ps:
        with ps; [
          numpy
          scipy
          sympy
          matplotlib
          ipython
          evdev # input-device scripts, alongside evtest (tools.nix)
        ]))
      basedpyright
      ruff
    ];
  };
}
