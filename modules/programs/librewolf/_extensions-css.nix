# Modus Vivendi for the extensions' own pages, through the colour variables
# each one already themes itself with. Extension pages live at a random
# moz-extension://<uuid>/, so each block matches on the page's path instead.
m: let
  # Bitwarden and Bonjourr keep colours as bare "r g b" triplets.
  triplet = c: builtins.replaceStrings [","] [" "] (m.rgb c);
  page = paths: ''moz-extension://[^/]+/(${paths})\\.html.*'';
in ''
  /* Bitwarden: popup, autofill menu and save bar. */
  @-moz-document regexp("${page "popup/index|overlay/[a-z-]+|notification/bar"}") {
    :root, body, .theme_dark {
      --color-background: ${triplet m.bg-main} !important;
      --color-background-alt: ${triplet m.bg-dim} !important;
      --color-background-alt2: ${triplet m.bg-inactive} !important;
      --color-background-alt3: ${triplet m.bg-inactive} !important;
      --color-background-alt4: ${triplet m.bg-dim} !important;
      --color-primary-100: ${triplet m.bg-blue-subtle} !important;
      --color-primary-300: ${triplet m.bg-completion} !important;
      --color-primary-600: ${triplet m.accent} !important;
      --color-primary-700: ${triplet m.fg-alt} !important;
      --color-secondary-100: ${triplet m.bg-inactive} !important;
      --color-secondary-300: ${triplet m.border} !important;
      --color-secondary-500: ${triplet m.fg-dim} !important;
      --color-secondary-600: ${triplet m.fg-dim} !important;
      --color-secondary-700: ${triplet m.fg-dim} !important;
      --color-success-600: ${triplet m.green} !important;
      --color-danger-600: ${triplet m.red} !important;
      --color-warning-600: ${triplet m.yellow} !important;
      --color-info-600: ${triplet m.blue-warmer} !important;
      --color-text-main: ${triplet m.fg-main} !important;
      --color-text-muted: ${triplet m.fg-dim} !important;
      --color-text-contrast: ${triplet m.bg-main} !important;
      --color-hover-default: ${m.rgba m.fg-main 0.08} !important;
      --tw-ring-offset-color: ${m.bg-main} !important;
    }
  }

  /* Stylus: its dark greys and teal accent. */
  @-moz-document regexp("${page "popup|edit|options|manage|install-usercss|sidepanel"}") {
    :root {
      --c100: ${m.bg-main} !important;
      --c95: ${m.bg-dim} !important;
      --c90: ${m.bg-dim} !important;
      --c85: ${m.bg-inactive} !important;
      --c80: ${m.bg-inactive} !important;
      --accent-1: ${m.accent} !important;
      --accent-2: ${m.blue-intense} !important;
      --accent-3: ${m.bg-completion} !important;
      --accent-4: ${m.bg-blue-subtle} !important;
      --accent-5: ${m.bg-blue-subtle} !important;
      --red1: ${m.red} !important;
    }
  }

  /* SponsorBlock: popup, options and help. */
  @-moz-document regexp("${page "popup|options/options|help/index"}") {
    :root {
      --sb-main-bg-color: ${m.bg-main} !important;
      --sb-main-fg-color: ${m.fg-main} !important;
      --sb-grey-bg-color: ${m.bg-dim} !important;
      --sb-grey-bg-active-color: ${m.bg-active} !important;
      --sb-grey-fg-color: ${m.fg-dim} !important;
      --sb-red-bg-color: ${m.bg-red-intense} !important;
      --sb-red-bg-active-color: ${m.red} !important;
      --sb-skip-profile-bg: ${m.bg-dim} !important;
      --sb-skip-profile-option-bg: ${m.bg-main} !important;
      --sb-skip-profile-highlighted: ${m.bg-red-nuanced} !important;
      --sb-skip-profile-disabled: ${m.border} !important;
    }
  }

  /* Sidebery: the panel, its settings page and its popups, greys for the
     selection like the address bar. */
  @-moz-document regexp("${page "sidebar/sidebar|page\\\\.setup/setup|popup\\\\.[a-z-]+/[a-z-]+"}") {
    :root, body, #root, #root.root {
      --frame-fg: ${m.fg-main} !important;
      --toolbar-fg: ${m.fg-main} !important;
      --popup-bg: ${m.bg-dim} !important;
      --popup-fg: ${m.fg-main} !important;
      --border: ${m.border} !important;
      --accent: ${m.accent} !important;
      --active-el-bg: ${m.bg-active} !important;
      --active-el-fg: ${m.fg-main} !important;
      --frame-el-bg: transparent !important;
      --frame-el-fg: ${m.fg-main} !important;
      --frame-el-overlay-hover-bg: ${m.rgba m.fg-main 0.06} !important;
      --frame-el-overlay-clicked-bg: ${m.rgba m.fg-main 0.1} !important;
      --frame-el-overlay-selected-bg: ${m.bg-inactive} !important;
      --frame-el-overlay-selected-border: ${m.border} !important;
      --toolbar-el-overlay-hover-bg: ${m.rgba m.fg-main 0.06} !important;
      --toolbar-el-overlay-clicked-bg: ${m.rgba m.fg-main 0.1} !important;
      --toolbar-el-overlay-selected-bg: ${m.bg-inactive} !important;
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

  /* Bonjourr, the new tab: a black page, Roboto Mono, and its settings
     panel in Modus greys with the blue accent. */
  @-moz-document regexp("moz-extension://[^/]+/index\\.html.*") {
    :root, [data-theme=dark], [data-theme=light] {
      --font-family: "Roboto Mono", monospace !important;
      --accent-color: ${triplet m.accent} !important;
      --danger-color: ${triplet m.red} !important;
      --color-green: ${triplet m.green} !important;
      --border-radius: 4px !important;
      --color-text: ${m.fg-main} !important;
      --color-light-text: ${m.fg-dim} !important;
      --color-param: ${triplet m.bg-dim} !important;
      --color-settings: ${m.bg-main} !important;
      --color-input: ${m.bg-inactive} !important;
      --color-input-outside: ${m.bg-inactive} !important;
      --color-border: ${m.border} !important;
      --color-areas: ${m.bg-inactive} !important;
      --color-areas-text: ${m.fg-main} !important;
      --color-placeholder: ${m.fg-dim} !important;
      --color-focused: ${m.bg-active} !important;
      --color-dialog: ${m.bg-dim} !important;
      --color-dialog-border: ${m.border} !important;
      --color-dialog-highlight: ${m.bg-active} !important;
    }
    body {
      background: ${m.bg-main} !important;
    }
  }
''
