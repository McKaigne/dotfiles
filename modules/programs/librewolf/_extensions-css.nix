# Sidebery's panel, settings page and popups in Modus greys, with the
# active and selected tabs in the accent like the address bar; the other extensions keep their own look.
# Extension pages live at a random moz-extension://<uuid>/, so each block
# matches on the page's path instead.
m: let
  page = paths: ''moz-extension://[^/]+/(${paths})\\.html.*'';
in ''
  /* Sidebery: the panel, its settings page and its popups, greys for the
     active and selected tabs in the accent like the address bar. */
  @-moz-document regexp("${page "sidebar/sidebar|page\\\\.setup/setup|popup\\\\.[a-z-]+/[a-z-]+"}") {
    :root, body, #root, #root.root {
      --frame-fg: ${m.fg-main} !important;
      --toolbar-fg: ${m.fg-main} !important;
      --popup-bg: ${m.bg-dim} !important;
      --popup-fg: ${m.fg-main} !important;
      --border: ${m.border} !important;
      --accent: ${m.accent} !important;
      --active-el-bg: ${m.accent} !important;
      --active-el-fg: ${m.on-accent} !important;
      --frame-el-bg: transparent !important;
      --frame-el-fg: ${m.fg-main} !important;
      --frame-el-overlay-hover-bg: ${m.rgba m.fg-main 0.06} !important;
      --frame-el-overlay-clicked-bg: ${m.rgba m.fg-main 0.1} !important;
      --frame-el-overlay-selected-bg: ${m.rgba m.accent 0.35} !important;
      --frame-el-overlay-selected-border: ${m.border} !important;
      --toolbar-el-overlay-hover-bg: ${m.rgba m.fg-main 0.06} !important;
      --toolbar-el-overlay-clicked-bg: ${m.rgba m.fg-main 0.1} !important;
      --toolbar-el-overlay-selected-bg: ${m.rgba m.accent 0.35} !important;
      --toolbar-el-overlay-selected-border: ${m.border} !important;
      --toolbar-el-overlay-active-bg: ${m.bg-active} !important;
      --toolbar-el-overlay-active-border: ${m.border} !important;
    }
  }
  @-moz-document regexp("${page "page\\\\.setup/setup|popup\\\\.[a-z-]+/[a-z-]+"}") {
    :root, body, #root, #root.root {
      --frame-bg: ${m.bg-main} !important;
      --toolbar-bg: ${m.bg-dim} !important;
    }
  }
''
