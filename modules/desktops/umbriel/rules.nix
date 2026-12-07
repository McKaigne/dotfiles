let
  style = import ../../appearance/_style.nix;
in {
  flake.modules.homeManager."desktop-umbriel" = {pkgs, ...}: let
    # Unfocused windows recede: darker, and faded by unfocusedOpacity (1.0,
    # no fade, in _style.nix). Samples are premultiplied, so fading scales
    # color and alpha together.
    fade = toString style.unfocusedOpacity;
    darken = pkgs.writeText "unfocused-darken.glsl" ''
      vec4 window(vec2 uv) {
        vec4 c = umbriel_sample(uv);
        return vec4(c.rgb * ${toString (1.0 - style.unfocusedDim)}, c.a) * ${fade};
      }
    '';
    # Helium stays solid: undo the translucency it picks up from the GTK glass
    # while keeping its theme colors. Faint pixels (shadows, antialiased
    # corners) are left alone so they don't turn into hard dark edges.
    solid = dim: alpha:
      pkgs.writeText "solid.glsl" ''
        vec4 window(vec2 uv) {
          vec4 c = umbriel_sample(uv);
          if (c.a < 0.3) return c * ${alpha};
          return vec4(c.rgb / c.a * ${toString dim}, 1.0) * ${alpha};
        }
      '';
    # Apps that draw an opaque window (Qt, Electron, CEF): their pure black
    # background becomes the shared glass, easing back to solid within the darkest greys so text
    # edges stay clean. Menus, covers and text are untouched.
    glass = dim: alpha:
      pkgs.writeText "glass.glsl" ''
        vec4 window(vec2 uv) {
          vec4 c = umbriel_sample(uv);
          float v = max(max(c.r, c.g), c.b) / max(c.a, 0.001);
          float a = mix(${toString style.opacity}, 1.0, smoothstep(0.0, 0.05, v));
          return vec4(c.rgb * ${toString dim}, c.a) * a * ${alpha};
        }
      '';
    glassApps = [
      "^[Ss]potify$"
      "^(com\\.github\\.wwmm\\.easyeffects|easyeffects)$"
      "^qt[56]ct$"
      "^(org\\.openrgb\\.OpenRGB|[Oo]pen[Rr][Gg][Bb])$"
      "^[Bb]itwarden$"
      "^(ONLYOFFICE|DesktopEditors|onlyoffice.*)$"
      "^(com\\.obsproject\\.Studio|obs)$"
    ];
  in {
    programs.umbriel.settings.effects.preset = {
      unfocused-darken = {
        kind = "window";
        shader = "${darken}";
      };
      solid = {
        kind = "window";
        shader = "${solid "1.0" "1.0"}";
      };
      solid-darken = {
        kind = "window";
        shader = "${solid (toString (1.0 - style.unfocusedDim)) fade}";
      };
      glass = {
        kind = "window";
        shader = "${glass "1.0" "1.0"}";
      };
      glass-darken = {
        kind = "window";
        shader = "${glass (toString (1.0 - style.unfocusedDim)) fade}";
      };
    };

    programs.umbriel.settings = {
      layer_rule = [
        {
          match.namespace = ''^noctalia-(bar-[^"]+|notification|dock|panel|attached-panel|osd|desktop-widget-[^"]*)$'';
          blur = true;
          blur_ignore_alpha = 0.5;
          blur_popups = true;
        }
        # Optimized blur reuses a cached blur of the wallpaper alone, so anything
        # that opens over windows would show the wallpaper instead of them. Blur
        # the live content behind panels, notifications and OSDs; the bar only
        # ever covers the wallpaper and keeps the cheap path.
        {
          match.namespace = "^noctalia-(notification|panel|attached-panel|osd)$";
          blur_optimized = false;
        }
      ];

      window_rule = [
        # Blur behind every window; it only shows where an app draws a translucent background.
        {
          match.app_id = ".*";
          blur = true;
        }
        # Floating windows (dialogs, pickers, PiP) open over other windows, so
        # the cached wallpaper blur would hide them; blur the live content.
        {
          match.is_floating = true;
          blur_optimized = false;
        }
        {
          match.is_focused = false;
          window_effect = "unfocused-darken";
        }
        {
          match.app_id = "^helium$";
          window_effect = "solid";
        }
        {
          match = {
            app_id = "^helium$";
            is_focused = false;
          };
          window_effect = "solid-darken";
        }
        {
          match.app_id = glassApps;
          window_effect = "glass";
        }
        {
          match = {
            app_id = glassApps;
            is_focused = false;
          };
          window_effect = "glass-darken";
        }
        # {
        #   match.app_id = "^(steam_app_[0-9]+|gamescope)$";
        #   hdr = "on";
        # }
        # {
        #   match.app_id = "^Minecraft[*]$";
        #   hdr = "fullscreen";
        # }
        {
          match.app_id = "^helium$";
          default_maximize = true;
        }
        # Visible locally, absent from screenshots and screen shares: the
        # personal browser, the password vault and the keyring unlock prompt.
        {
          match.app_id = ["^librewolf$" "^[Bb]itwarden$" "^gcr-prompter$"];
          block_capture = true;
        }
        # Scratchpad windows too: a share shows what's behind them.
        {
          match.is_scratchpad = true;
          block_capture = true;
        }
        {
          match.title = "^(Picture-in-Picture|Picture in picture)$";
          default_floating = true;
          default_maximize = false;
          default_position = {
            x = 20;
            y = 20;
            anchor = "bottom_right";
          };
        }

        {
          match.app_id = "^dev\\.noctalia\\.luciole-chooser$";
          default_floating = true;
          default_floating_size_px = {
            width = 960;
            height = 600;
          };
        }
        {
          match.app_id = "^dev\\.noctalia\\.UmbrielSharePicker$";
          default_floating = true;
          default_floating_size_px = {
            width = 800;
            height = 600;
          };
        }
      ];
    };
  };
}
