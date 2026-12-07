{
  inputs,
  config,
  ...
}: let
  flakeConfig = config;
in {
  flake.modules.nixos.librewolf = {
    config,
    pkgs,
    ...
  }: let
    system = pkgs.stdenv.hostPlatform.system;
    ff = inputs.firefox-addons.packages.${system};

    xpiPath = addon: "file://${addon}/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}/${addon.addonId}.xpi";
  in {
    home-manager.sharedModules = [
      flakeConfig.flake.modules.homeManager.librewolf
    ];

    nixpkgs.overlays = [
      (_final: prev: {
        librewolf = prev.librewolf.override {
          nativeMessagingHosts = [
            prev.tridactyl-native
          ];
        };
      })
    ];

    environment.systemPackages = with pkgs; [
      tridactyl-native
    ];

    environment.etc."librewolf/policies/policies.json".text = builtins.toJSON {
      policies = {
        DisableAppUpdate = true;
        DisableTelemetry = true;
        DisablePocket = true;
        DisableFirefoxStudies = true;
        DisableFeedbackCommands = true;
        OverrideFirstRunPage = "";
        OverridePostUpdatePage = "";

        ExtensionSettings = {
          "uBlock0@raymondhill.net" = {
            installation_mode = "force_installed";
            install_url = xpiPath ff.ublock-origin;
          };
          "{446900e4-71c2-419f-a6a7-df9c091e268b}" = {
            installation_mode = "force_installed";
            install_url = xpiPath ff.bitwarden;
          };
          "{c84d89d9-a826-4015-957b-affebd9eb603}" = {
            installation_mode = "force_installed";
            install_url = xpiPath ff.mal-sync;
          };
          "sponsorBlocker@ajay.app" = {
            installation_mode = "force_installed";
            install_url = xpiPath ff.sponsorblock;
          };
          "tridactyl.vim@cmcaine.co.uk" = {
            installation_mode = "force_installed";
            install_url = xpiPath ff.tridactyl;
          };
          "{3c078156-979c-498b-8990-85f7987dd929}" = {
            installation_mode = "force_installed";
            install_url = xpiPath ff.sidebery;
          };
          "addon@darkreader.org" = {
            installation_mode = "force_installed";
            install_url = xpiPath ff.darkreader;
          };
          "{7a7a4a92-a2a0-41d1-9fd7-1e92480d612d}" = {
            installation_mode = "force_installed";
            install_url = xpiPath ff.stylus;
          };
          "enhancerforyoutube@maximerf.addons.mozilla.org" = {
            installation_mode = "force_installed";
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/enhancer-for-youtube/latest.xpi";
          };
          "{26b4f076-089c-4c69-8497-44b7e5c9faef}" = {
            installation_mode = "force_installed";
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/socialfocus/latest.xpi";
          };
          # Bonjourr, the new tab page.
          "{4f391a9e-8717-4ba6-a5b1-488a34931fcb}" = {
            installation_mode = "force_installed";
            install_url = xpiPath ff.bonjourr-startpage;
          };
        };

        # uBlock's dashboard and popup in its dark theme, accented Modus blue.
        "3rdparty".Extensions."uBlock0@raymondhill.net".userSettings = [
          ["uiTheme" "dark"]
          ["uiAccentCustom" "true"]
          ["uiAccentCustom0" (import ../../appearance/_modus.nix).accent]
        ];

        Preferences = {
          "network.trr.mode" = {
            Value = 3;
            Status = "locked";
          };
          "network.trr.uri" = {
            Value = "https://dns.quad9.net/dns-query";
            Status = "locked";
          };
          # Lets the window behind the toolbars be translucent (see userChrome.css).
          "browser.tabs.allow_transparent_browser" = {
            Value = true;
            Status = "locked";
          };
          # Gives the Wayland window an alpha channel for that translucency.
          "widget.transparent-windows" = {
            Value = true;
            Status = "locked";
          };
          # Open files through the desktop portal's picker (Luciole), which
          # is in Modus Vivendi too, instead of LibreWolf's GTK dialog.
          "widget.use-xdg-desktop-portal.file-picker" = {
            Value = 1;
            Status = "locked";
          };
          # LibreWolf's resistFingerprinting tells every site the system is in
          # light mode, fakes the time zone and canvas, and breaks logins and
          # web apps. Use Firefox's own lighter fingerprinting protection
          # instead, minus the light-mode lie, so sites see dark mode.
          "privacy.resistFingerprinting" = {
            Value = false;
            Status = "locked";
          };
          "privacy.fingerprintingProtection" = {
            Value = true;
            Status = "locked";
          };
          "privacy.fingerprintingProtection.overrides" = {
            Value = "-CSSPrefersColorScheme";
            Status = "locked";
          };
          # Firefox's standard tracking protection instead of strict, with
          # the exceptions that keep sign-ins and embeds working.
          "browser.contentblocking.category" = {
            Value = "standard";
            Status = "locked";
          };
          "privacy.trackingprotection.allow_list.convenience.enabled" = {
            Value = true;
            Status = "locked";
          };
          # Full referrers across sites, as Firefox sends them; some logins
          # and payment pages check them.
          "network.http.referer.XOriginTrimmingPolicy" = {
            Value = 0;
            Status = "locked";
          };
          # WebGL is already on; WebGPU too, for 3D and in-browser AI.
          "dom.webgpu.enabled" = {
            Value = true;
            Status = "locked";
          };
          # Dark browser UI and dark built-in pages (0 = dark), whatever the
          # system says; sites already get prefers-color-scheme: dark above.
          "browser.theme.toolbar-theme" = {
            Value = 0;
            Status = "locked";
          };
          "browser.theme.content-theme" = {
            Value = 0;
            Status = "locked";
          };
          # Classic toolbar, not the 157 "Nova" redesign: userChrome.css's glass
          # targets the classic structure (Nova left hyde's bar solid black).
          "browser.theme.nova.enabled" = {
            Value = false;
            Status = "locked";
          };
          "toolkit.legacyUserProfileCustomizations.stylesheets" = {
            Value = true;
            Status = "locked";
          };
          "privacy.clearOnShutdown.cookies" = {
            Value = false;
            Status = "locked";
          };
          "privacy.clearOnShutdown_v2.cookiesAndStorage" = {
            Value = false;
            Status = "locked";
          };
          "privacy.clearOnShutdown.history" = {
            Value = false;
            Status = "locked";
          };
          "network.cookie.lifetimePolicy" = {
            Value = 0;
            Status = "locked";
          };
          "ui.systemUsesDarkTheme" = {
            Value = 1;
            Status = "locked";
          };
          "layout.css.prefers-color-scheme.content-override" = {
            Value = 0;
            Status = "locked";
          };
          "browser.in-content.dark-mode" = {
            Value = true;
            Status = "locked";
          };
          "browser.startup.page" = {
            Value = 3;
            Status = "locked";
          };
          "browser.sessionstore.resume_from_crash" = {
            Value = true;
            Status = "locked";
          };
          "browser.sessionstore.max_resumed_crashes" = {
            Value = -1;
            Status = "locked";
          };
          "browser.sessionstore.resuming_after_os_restart" = {
            Value = true;
            Status = "locked";
          };
          "font.name.sans-serif.x-western" = {
            Value = "Roboto Mono";
            Status = "locked";
          };
          "font.name.serif.x-western" = {
            Value = "Roboto Mono";
            Status = "locked";
          };
          "font.name.monospace.x-western" = {
            Value = "Roboto Mono";
            Status = "locked";
          };
          "font.default.x-western" = {
            Value = "monospace";
            Status = "locked";
          };
        };
      };
    };

    environment.etc."firefox/policies/policies.json".source =
      config.environment.etc."librewolf/policies/policies.json".source;
  };

  flake.modules.homeManager.librewolf = {
    config,
    lib,
    pkgs,
    ...
  }: let
    ff = inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system};
    # The chrome sheets take their colors from Modus Vivendi and their glass
    # percentage from the shared style.
    m = import ../../appearance/_modus.nix;
    fillCss = file:
      builtins.replaceStrings ["@GLASS_PERCENT@" "@RADIUS@" "@BG@" "@FG@" "@CARD@" "@BORDER@" "@ACCENT@" "@ACTIVE@"] [
        (toString (builtins.floor ((import ../../appearance/_style.nix).opacity * 100)))
        (toString (import ../../appearance/_style.nix).radius)
        m.bg-main
        m.fg-main
        m.bg-dim
        m.border
        m.accent
        m.bg-active
      ] (builtins.readFile file);

    # Dark Reader hard-codes its teal UI colours, so recolour its own
    # stylesheets at build time: each of its colours maps to a Modus one as
    # a background ("bg") or as text, borders and icons ("fg").
    darkreaderUi = pkgs.runCommand "darkreader-modus.css" {
      nativeBuildInputs = [pkgs.unzip pkgs.python3];
      colours = builtins.toJSON {
        "20,30,36" = { bg = m.bg-main; fg = m.bg-main; };
        "25,57,69" = { bg = m.bg-dim; fg = m.border; };
        "49,110,125" = { bg = m.bg-completion; fg = m.accent; };
        "83,161,179" = { bg = m.bg-completion; fg = m.accent; };
        "117,180,194" = { bg = m.bg-completion; fg = m.accent; };
        "37,84,97" = { bg = m.bg-inactive; fg = m.border; };
        "233,108,76" = { bg = m.bg-red-intense; fg = m.red; };
        "219,66,69" = { bg = m.bg-red-intense; fg = m.red; };
        "59,192,119" = { bg = m.bg-added; fg = m.green; };
        "138,143,146" = { bg = m.bg-inactive; fg = m.fg-dim; };
      };
      passAsFile = ["colours"];
    } ''
      unzip -q "${ff.darkreader}/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}/${ff.darkreader.addonId}.xpi" 'ui/*' -d xpi
      python3 -I ${./_recolor.py} "$coloursPath" 'moz-extension://[^/]+/ui/(popup|options)/index\\.html.*' \
        xpi/ui/popup/style.css xpi/ui/options/style.css > $out
    '';

    # Dark Reader's whole theme with Modus's black and white for sites. An
    # import replaces the whole theme, so the rest are its defaults.
    darkreaderSettings = builtins.toJSON {
      theme = {
        mode = 1;
        brightness = 100;
        contrast = 100;
        grayscale = 0;
        sepia = 0;
        useFont = false;
        fontFamily = "Open Sans";
        textStroke = 0;
        engine = "dynamicTheme";
        stylesheet = "";
        darkSchemeBackgroundColor = m.bg-main;
        darkSchemeTextColor = m.fg-main;
        lightSchemeBackgroundColor = "#dcdad7";
        lightSchemeTextColor = "#181a1b";
        scrollbarColor = "";
        selectionColor = "auto";
        styleSystemControls = false;
        lightColorScheme = "Default";
        darkColorScheme = "Default";
        immediateModify = false;
      };
    };

    # Every extension's toolbar button lives in the puzzle-piece menu.
    extensionButtons = [
      "tridactyl_vim_cmcaine_co_uk-browser-action"
      "ublock0_raymondhill_net-browser-action"
      "sponsorblocker_ajay_app-browser-action"
      "enhancerforyoutube_maximerf_addons_mozilla_org-browser-action"
      "addon_darkreader_org-browser-action"
      "_7a7a4a92-a2a0-41d1-9fd7-1e92480d612d_-browser-action"
      "_c84d89d9-a826-4015-957b-affebd9eb603_-browser-action"
      "_26b4f076-089c-4c69-8497-44b7e5c9faef_-browser-action"
      "_446900e4-71c2-419f-a6a7-df9c091e268b_-browser-action"
      "_4f391a9e-8717-4ba6-a5b1-488a34931fcb_-browser-action"
    ];
    sideberyButton = "_3c078156-979c-498b-8990-85f7987dd929_-browser-action";

    # Sidebery, back, forward and reload, the address bar between two
    # springs, downloads and the puzzle piece.
    toolbar = builtins.toJSON {
      placements = {
        nav-bar = [
          sideberyButton
          "back-button"
          "forward-button"
          "stop-reload-button"
          "customizableui-special-spring1"
          "vertical-spacer"
          "urlbar-container"
          "customizableui-special-spring2"
          "downloads-button"
          "unified-extensions-button"
        ];
        unified-extensions-area = extensionButtons;
        widget-overflow-fixed-list = [];
        toolbar-menubar = ["menubar-items"];
        TabsToolbar = [
          "tabbrowser-tabs"
          "new-tab-button"
          "customizableui-special-spring3"
          "alltabs-button"
          "smartwindow-group-tabs-button"
          "ai-window-toggle"
        ];
        vertical-tabs = [];
        PersonalToolbar = ["personal-bookmarks"];
      };
      seen = ["reset-pbm-toolbar-button" "developer-button" "screenshot-button" sideberyButton] ++ extensionButtons;
      dirtyAreaCache = [
        "nav-bar"
        "TabsToolbar"
        "vertical-tabs"
        "toolbar-menubar"
        "PersonalToolbar"
        "unified-extensions-area"
        "widget-overflow-fixed-list"
      ];
      currentVersion = 26;
      newElementCount = 10;
    };
  in {
    home.sessionVariables.BROWSER = lib.getExe pkgs.librewolf;

    xdg.configFile."tridactyl/tridactylrc" = {
      text = ''
        colourscheme modus
      '';
      force = true;
    };
    home.file.".tridactylrc" = {
      text = ''
        colourscheme modus
      '';
      force = true;
    };
    xdg.configFile."tridactyl/themes/modus.css".text = import ./_tridactyl-theme.nix m;

    # Import once in Dark Reader: Settings, Manage settings, Import settings.
    xdg.configFile."darkreader/modus-vivendi.json".text = darkreaderSettings;

    programs.librewolf = {
      enable = true;
      profiles.default = {
        id = 0;
        name = "default";
        isDefault = true;
        extensions = {
          force = true;
          packages = [
            ff.ublock-origin
            ff.bitwarden
            ff.mal-sync
            ff.sponsorblock
            ff.tridactyl
            ff.sidebery
            ff.darkreader
            ff.stylus
            ff.bonjourr-startpage
          ];
        };
        # Brave Search by default, with its own index; @b picks it too.
        search = {
          force = true;
          default = "brave";
          privateDefault = "brave";
          engines.brave = {
            name = "Brave";
            urls = [{template = "https://search.brave.com/search?q={searchTerms}";}];
            icon = "https://search.brave.com/favicon.ico";
            definedAliases = ["@b"];
          };
        };
        # Written to user.js, so the toolbar resets to this on every start.
        settings."browser.uiCustomization.state" = toolbar;
        userChrome = fillCss ./userChrome.css;
        userContent = lib.concatStringsSep "\n" [
          (fillCss ./userContent.css)
          (import ./_extensions-css.nix m)
          (builtins.readFile darkreaderUi)
        ];
      };
    };
  };
}
