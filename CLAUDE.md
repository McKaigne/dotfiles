# /etc/nixos

- End every system change by saying exactly what applies it: which rebuild
  (`nr` here on hyde, `nrc` for castor, `nrh` for hyde from castor), and
  whether an app restart (e.g. `er`) or a logout is needed. Say when
  nothing is needed.
- After a change that builds, commit and push without asking. Commit only the
  files you changed; leave other uncommitted work alone.
- Stage new files with `git add` before `nix build` or `nix eval` (flakes
  ignore untracked files). Because `nr`/`nrc`/`nrh` run `git add -A`, do not
  drop `.gitignore` patterns while matching files may still exist on either host.
- For unfree packages from external flakes (e.g., `firefox-addons`), use the
  flake's overlay (`pkgs.firefox-addons`) instead of `inputs.<name>.packages`
  so the host's `nixpkgs.config.allowUnfree = true` applies.
