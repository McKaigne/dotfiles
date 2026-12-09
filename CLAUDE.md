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
- Keep the dendritic layout: one module per language in `modules/development/`
  (like `cpp.nix`), a `modules/programs/<app>/default.nix` directory for any
  program with companion config files, and shared media (wallpapers, avatar)
  in `assets/`.
- Keep `hyde` and `castor` on the same 96 DPI baseline (`XFT_DPI = "96"`,
  Foot `dpi-aware = "no"`) and scale sizes centrally in
  `modules/appearance/_style.nix` so sizing stays uniform across hosts.
- Manage LibreWolf extensions through NixOS `policies.json` (`ExtensionSettings`
  `force_installed` / `blocked`), not Home Manager profile symlinks, so
  auto-updates stay clean and removals uninstall cleanly on both hosts.
- Emacs 31 PGTK & OpenType quirks: pass `:mask 'heuristic` (with 2x `viewBox`
  + `:scale 0.5` supersampling) to `svg-image` for transparent SVG pills over
  `alpha-background`; bake `ss`/`cv` lookups into `calt` in
  `modules/system/fonts.nix` (and mirror any `cmap`-baked glyphs in `calt`
  coverages); use `(STR-CHAR REGEXP)` pairs in `ligature-set-ligatures` for
  1-char alternates; add lazy modes (`org`, `markdown-mode`, `dirvish-widgets`,
  etc.) to `after-init-hook` `with-eval-after-load` for `deus-quiet-faces`.
- When testing built Emacs before `nr`, point `FONTCONFIG_FILE` at a temporary
  XML `<include>`ing `$HYDE/etc/fonts/conf.d` and `local.conf` (never
  `fonts.conf`, which hardcodes `/etc/fonts/conf.d`), and clear `/tmp/verify-*`
  before each run.
