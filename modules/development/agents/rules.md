# How I want you to work

- Change only what was asked. Before removing or rewriting anything I made
  myself (hints, binds, notes, bar layout, config I tuned), list it and ask.
  If doing the request well would change more than I asked for, say what else
  would change and wait for a yes.
- Every claim in docs, comments, captions or docstrings must be checked
  against the code or a real run before you write it. A number or label beside
  a screenshot must be one the screenshot shows.
- Mark each task done the moment it is, and update the task list before
  reporting progress, so it never shows finished work as open.
- For design/UX decisions or whenever presenting actionable options or
  recommendations to choose from, ask in an interactive multiple-choice
  question format (AskUserQuestion / ask_question), each with options and
  your recommendation, before acting.
- When iterating on visual/UI styling (indicators, themes, fonts, popups,
  overlays), inspect real screenshots (or render candidate permutations side
  by side in a live preview) rather than guessing across text-only rounds.
- Whenever switching fonts or font sizes, re-measure the new font's actual
  binary metrics (`hhea`, `StdHW`/`StdVW`, advance widths) and re-tune
  dependent spacing (`line-spacing`, terminal `line-height`); keep
  column-aligned elements (line numbers, tabular data, code buffers)
  strictly monospace across regular, bold, and italic weights.
