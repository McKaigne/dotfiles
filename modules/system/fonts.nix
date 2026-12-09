let
  style = import ../appearance/_style.nix;
in {
  nixos.base = {pkgs, ...}: let
    # Bake Monaspace liga and ss01-ss10 lookups into calt alongside Texture
    # Healing so HarfBuzz/Pango apps (including Emacs 31) render both by default.
    monaspace-nf-ligatures = pkgs.runCommand "monaspace-nf-ligatures-${pkgs.monaspace.version}" {
      nativeBuildInputs = [(pkgs.python3.withPackages (p: [p.fonttools]))];
    } ''
      mkdir -p $out/share/fonts/opentype
      python3 - "${pkgs.monaspace.nerdfonts}/share/fonts/opentype" "$out/share/fonts/opentype" << 'EOF'
      import glob, os, sys
      from fontTools.ttLib import TTFont

      src_dir, dst_dir = sys.argv[1], sys.argv[2]
      want = {"liga", "ss01", "ss02", "ss03", "ss04", "ss05", "ss06", "ss07", "ss08", "ss09", "ss10"}
      files = []
      for fam in ("Neon", "Xenon", "Radon", "Krypton"):
          for weight in ("Light", "Regular", "Medium", "SemiBold", "Bold"):
              files.extend(glob.glob(f"{src_dir}/Monaspace{fam}NF-{weight}.otf"))
              if weight != "Regular":
                  files.extend(glob.glob(f"{src_dir}/Monaspace{fam}NF-{weight}Italic.otf"))
          files.extend(glob.glob(f"{src_dir}/Monaspace{fam}NF-Italic.otf"))

      for src in sorted(set(files)):
          font = TTFont(src)
          if "GSUB" in font:
              gsub = font["GSUB"].table
              extra = []
              for fr in gsub.FeatureList.FeatureRecord:
                  if fr.FeatureTag in want:
                      for idx in fr.Feature.LookupListIndex:
                          if idx not in extra:
                              extra.append(idx)
              for fr in gsub.FeatureList.FeatureRecord:
                  if fr.FeatureTag == "calt":
                      for idx in extra:
                          if idx not in fr.Feature.LookupListIndex:
                              fr.Feature.LookupListIndex.append(idx)
          font.save(os.path.join(dst_dir, os.path.basename(src)))
      EOF
    '';
  in {
    fonts.packages = with pkgs; [
      monaspace-nf-ligatures
      nerd-fonts.symbols-only
      noto-fonts
      noto-fonts-color-emoji
      noto-fonts-cjk-sans
    ];

    fonts.fontconfig = {
      antialias = true;
      hinting = {
        enable = true;
        style = "slight";
        autohint = false;
      };
      subpixel = {
        rgba = "rgb";
        lcdfilter = "default";
      };
      defaultFonts = {
        sansSerif = [style.sansFont "Noto Sans"];
        serif = [style.serifFont style.font "Noto Serif"];
        monospace = [style.font "Symbols Nerd Font Mono"];
        emoji = ["Noto Color Emoji"];
      };
      localConf = ''
        <?xml version="1.0"?>
        <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
        <fontconfig>
          <match target="font">
            <test name="family" compare="contains">
              <string>Monaspace</string>
            </test>
            <edit name="fontfeatures" mode="append">
              <string>calt</string>
              <string>liga</string>
              <string>ss01</string>
              <string>ss02</string>
              <string>ss03</string>
              <string>ss04</string>
              <string>ss05</string>
              <string>ss06</string>
              <string>ss07</string>
              <string>ss08</string>
              <string>ss09</string>
              <string>ss10</string>
            </edit>
          </match>
        </fontconfig>
      '';
    };
  };
}
