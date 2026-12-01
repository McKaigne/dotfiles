# /etc/nixos

- End every system change by saying exactly what applies it: which rebuild
  (`nr` here on hyde, `nrc` for castor, `nrh` for hyde from castor), and
  whether an app restart (e.g. `erestart`) or a logout is needed. Say when
  nothing is needed (gui.toml edits are live).
- After a change that builds, commit and push without asking. Commit only the
  files you changed; leave other uncommitted work alone.
