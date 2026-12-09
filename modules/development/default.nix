# Programming, for hosts that import `development`: per-language toolchains
# and language servers (cpp.nix, rust.nix, python.nix, go.nix, nix.nix,
# shell.nix, markup.nix), direnv, and CLI tools. Their Home Manager half is the
# `development` module the files beside this one add to.
{config, ...}: {
  flake.modules.nixos.development = {
    home-manager.sharedModules = [config.flake.modules.homeManager.development];
  };
}
