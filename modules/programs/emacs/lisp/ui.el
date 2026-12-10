;;; ui.el -*- lexical-binding: t -*-

(add-to-list 'default-frame-alist `(alpha-background . ,deus-glass))
(add-to-list 'default-frame-alist '(borders-respect-alpha-background . t))
(defconst deus-popup-alpha 92
  "Background opacity percentage for floating popups and child frames.")
(set-fringe-mode '(6 . 0))
(setq-default line-spacing 0.05)
(setq x-underline-at-descent-line t
      underline-minimum-offset 2)

(defun deus-prose-line-spacing ()
  "Use editorial leading (~1.50x em) in long-form prose and documentation."
  (setq-local line-spacing 0.12))

(dolist (hook '(org-mode-hook markdown-mode-hook nov-mode-hook
                help-mode-hook helpful-mode-hook devdocs-mode-hook
                Info-mode-hook Man-mode-hook))
  (add-hook hook #'deus-prose-line-spacing))

(defun deus-dense-line-spacing ()
  "Use Lilex's natural leading (~1.36x em) in scannable lists, tables, and prompts."
  (setq-local line-spacing 0))

(dolist (hook '(dired-mode-hook csv-mode-hook deus-sheet-mode-hook
                sqlite-mode-hook minibuffer-setup-hook))
  (add-hook hook #'deus-dense-line-spacing))

(set-face-attribute 'default nil :family deus-font :weight 'regular)
(set-face-attribute 'fixed-pitch nil :family deus-font)
(set-face-attribute 'fixed-pitch-serif nil :family deus-serif-font)
(set-face-attribute 'variable-pitch nil :family deus-sans-font)

(defun deus-fontsets (&optional frame)
  "Ensure Nerd icons, braille and emoji glyphs resolve cleanly on FRAME."
  (when (display-graphic-p frame)
    (set-fontset-font t '(#xe000 . #xffdd) (font-spec :family "Symbols Nerd Font Mono") frame 'prepend)
    (set-fontset-font t '(#xf0000 . #xfffff) (font-spec :family "Symbols Nerd Font Mono") frame 'prepend)
    (set-fontset-font t '(#xe000 . #xffdd) (font-spec :family deus-icon-font) frame 'prepend)
    (set-fontset-font t '(#xf0000 . #xfffff) (font-spec :family deus-icon-font) frame 'prepend)
    ;; Lilex has no Braille glyphs; DejaVu Sans renders clean empty U+2800 with no guide dots.
    (set-fontset-font t '(#x2800 . #x28ff) (font-spec :family "DejaVu Sans") frame 'prepend)
    (set-fontset-font t 'emoji (font-spec :family "Noto Color Emoji") frame 'prepend)))

(add-hook 'after-make-frame-functions #'deus-fontsets)
(add-to-list 'face-font-rescale-alist '("DejaVu Sans" . 0.82))
(deus-fontsets)

(use-package nerd-icons
  :demand t
  :custom
  (nerd-icons-font-family deus-icon-font))

(defvar deus-nerd-icons-colors
  '((red . red) (lred . red-faint) (dred . red-warmer) (red-alt . red-cooler)
    (green . green) (lgreen . green-faint) (dgreen . green-cooler)
    (yellow . yellow) (lyellow . yellow-faint) (dyellow . yellow-warmer)
    (blue . blue) (lblue . blue-faint) (dblue . blue-cooler) (blue-alt . blue-warmer)
    (maroon . magenta-warmer) (lmaroon . magenta-faint) (dmaroon . red-cooler)
    (purple . magenta-cooler) (lpurple . magenta-faint) (dpurple . magenta-intense)
    (purple-alt . magenta-warmer)
    (orange . yellow-warmer) (lorange . yellow-faint) (dorange . red-warmer)
    (cyan . cyan) (lcyan . cyan-faint) (dcyan . cyan-cooler) (cyan-alt . cyan-warmer)
    (pink . magenta) (lpink . magenta-faint) (dpink . magenta-warmer)
    (silver . fg-dim) (lsilver . fg-main) (dsilver . border))
  "Each nerd-icons colour face, without its prefix, and its Modus colour.")

(defun deus-nerd-icons-faces (&rest _)
  "Paint nerd-icons' colour faces with the matching Modus colours."
  (when (fboundp 'modus-themes-get-color-value)
    (pcase-dolist (`(,name . ,color) deus-nerd-icons-colors)
      (when-let* ((face (intern-soft (format "nerd-icons-%s" name)))
                  ((facep face)))
        (set-face-attribute face nil :foreground (modus-themes-get-color-value color))))))

(add-hook 'enable-theme-functions #'deus-nerd-icons-faces 90)

;;; Catppuccin Mocha SVG icons

(defvar deus-catppuccin-theme nil
  "Cached parsed `theme.json' hash-table from Catppuccin Mocha icons.")

(defvar deus-catppuccin-image-cache (make-hash-table :test #'equal)
  "Cache mapping (SVG-PATH . HEIGHT) to Emacs SVG image specs.")

(defconst deus-catppuccin-extra-extensions
  '(("el" . "lisp")
    ("elc" . "lisp")
    ("fish" . "bash")
    ("templ" . "go-template")
    ("org" . "org"))
  "Extension overrides bridging Emacs modes to Catppuccin Mocha SVG keys.")

(defconst deus-catppuccin-mode-alist
  '((emacs-lisp-mode . "lisp")
    (lisp-interaction-mode . "lisp")
    (org-mode . "org")
    (org-agenda-mode . "org")
    (go-ts-mode . "go")
    (go-mod-ts-mode . "go-mod")
    (templ-ts-mode . "go-template")
    (c++-ts-mode . "cpp")
    (c++-mode . "cpp")
    (c-ts-mode . "c")
    (c-mode . "c")
    (rust-ts-mode . "rust")
    (rust-mode . "rust")
    (python-ts-mode . "python")
    (python-mode . "python")
    (nix-ts-mode . "nix")
    (nix-mode . "nix")
    (markdown-mode . "markdown")
    (gfm-mode . "markdown")
    (fish-mode . "bash")
    (sh-mode . "bash")
    (bash-ts-mode . "bash")
    (cmake-ts-mode . "cmake")
    (dockerfile-ts-mode . "docker")
    (LaTeX-mode . "latex")
    (latex-mode . "latex")
    (pdf-view-mode . "pdf")
    (dired-mode . "_folder_open")
    (magit-mode . "git")
    (deus-sheet-mode . "csv")
    (sqlite-mode . "database"))
  "Major-mode to Catppuccin Mocha icon key fallback for non-file buffers.")

(defun deus-catppuccin-theme-data ()
  "Return the cached Catppuccin Mocha `theme.json' table, or nil when unavailable."
  (or deus-catppuccin-theme
      (when-let* ((dir (bound-and-true-p deus-catppuccin-icons-dir))
                  (json-path (expand-file-name "theme.json" dir))
                  ((file-readable-p json-path)))
        (setq deus-catppuccin-theme
              (with-temp-buffer
                (insert-file-contents json-path)
                (json-parse-buffer :object-type 'hash-table))))))

(defun deus-catppuccin-def-path (key)
  "Return full SVG path for Catppuccin definition KEY, or nil."
  (when-let* ((key)
              (theme (deus-catppuccin-theme-data))
              (defs (gethash "iconDefinitions" theme))
              (def (gethash key defs))
              (rel (gethash "iconPath" def))
              (full (expand-file-name rel deus-catppuccin-icons-dir))
              ((file-exists-p full)))
    full))

(defun deus-catppuccin-icon-path (name &optional is-dir expanded)
  "Resolve SVG icon path for file/directory NAME (with IS-DIR and EXPANDED)."
  (when-let* ((theme (deus-catppuccin-theme-data))
              (base (file-name-nondirectory (directory-file-name name)))
              (lower (downcase base)))
    (if is-dir
        (let* ((fmap (gethash (if expanded "folderNamesExpanded" "folderNames") theme))
               (fallback (gethash (if expanded "folderExpanded" "folder") theme))
               (key (or (and fmap (gethash lower fmap))
                        (and expanded (gethash lower (gethash "folderNames" theme)))
                        fallback)))
          (deus-catppuccin-def-path key))
      (let* ((fnames (gethash "fileNames" theme))
             (fexts (gethash "fileExtensions" theme))
             (parts (split-string lower "\\."))
             (ext-key nil))
        (when (cdr parts)
          (let ((i 1))
            (while (and (< i (length parts)) (not ext-key))
              (let ((sub (mapconcat #'identity (nthcdr i parts) ".")))
                (setq ext-key (or (cdr (assoc sub deus-catppuccin-extra-extensions))
                                  (and fexts (gethash sub fexts)))))
              (setq i (1+ i)))))
        (deus-catppuccin-def-path
         (or (and fnames (gethash base fnames))
             (and fnames (gethash lower fnames))
             ext-key
             (gethash "file" theme)))))))

(defun deus-catppuccin-svg-string (svg-path &optional height face)
  "Return a single-glyph propertized string displaying SVG-PATH at HEIGHT."
  (when svg-path
    (let* ((h (or height 18))
           (key (cons svg-path h))
           (img (or (gethash key deus-catppuccin-image-cache)
                    (puthash key (create-image svg-path 'svg nil :height h :ascent 'center)
                             deus-catppuccin-image-cache))))
      (if face
          (propertize " " 'display img 'face face)
        (propertize " " 'display img)))))

(defun deus-svg-icon-for-file (filename &optional height face)
  "Return a Catppuccin Mocha SVG icon for FILENAME in GUI, or `nerd-icons' fallback."
  (or (and (display-graphic-p)
           (image-type-available-p 'svg)
           (deus-catppuccin-svg-string (deus-catppuccin-icon-path filename nil nil) height face))
      (nerd-icons-icon-for-file filename)))

(defun deus-svg-icon-for-dir (dirname &optional expanded height face)
  "Return a Catppuccin Mocha SVG icon for DIRNAME in GUI, or `nerd-icons' fallback."
  (or (and (display-graphic-p)
           (image-type-available-p 'svg)
           (deus-catppuccin-svg-string (deus-catppuccin-icon-path dirname t expanded) height face))
      (nerd-icons-icon-for-dir dirname)))

(defun deus-svg-icon-for-buffer (&optional height face)
  "Return a Catppuccin Mocha SVG icon for the current buffer, or `nerd-icons' fallback."
  (or (and (display-graphic-p)
           (image-type-available-p 'svg)
           (deus-catppuccin-theme-data)
           (if buffer-file-name
               (deus-catppuccin-svg-string
                (deus-catppuccin-icon-path buffer-file-name nil nil) height face)
             (when-let* ((entry (seq-find (lambda (cell) (derived-mode-p (car cell)))
                                          deus-catppuccin-mode-alist)))
               (deus-catppuccin-svg-string
                (deus-catppuccin-def-path (cdr entry)) height face))))
      (nerd-icons-icon-for-buffer)))

(defvar deus-flat-faces
  '(tab-bar tab-bar-tab tab-bar-tab-inactive tab-line tab-line-tab
    tab-line-tab-active tab-line-tab-inactive tab-line-tab-current))

(defun deus-flatten-frame (&rest _)
  "Give bars, fringes and dividers the theme's background, with no borders."
  (let ((background (or (let ((bg (face-background 'default (seq-find #'display-graphic-p
                                                                     (frame-list))
                                                   t)))
                          (and (stringp bg) (string-match-p "\\`#[[:xdigit:]]\\{6\\}\\'" bg) bg))
                        (and (fboundp 'modus-themes-get-color-value)
                             (modus-themes-get-color-value 'bg-main))))
        (border (and (fboundp 'modus-themes-get-color-value)
                     (modus-themes-get-color-value 'border))))
    (when (and (stringp background) (string-match-p "\\`#[[:xdigit:]]\\{6\\}\\'" background))
      (dolist (face '(header-line header-line-inactive))
        (when (facep face)
          (set-face-attribute face nil :background 'unspecified :box nil
                              :overline nil :underline nil)))
      (dolist (face deus-flat-faces)
        (when (facep face)
          (set-face-attribute face nil :background background :box nil
                              :overline nil :underline nil)))
      (dolist (face '(mode-line-highlight header-line-highlight))
        (when (facep face)
          (set-face-attribute face nil :box nil)))
      (dolist (face '(fringe internal-border))
        (set-face-attribute face nil :background background))
      (set-face-attribute 'vertical-border nil
                          :foreground (or border background)
                          :background background)
      (dolist (face '(window-divider window-divider-first-pixel window-divider-last-pixel))
        (set-face-attribute face nil :foreground background :background background)))))

(add-hook 'enable-theme-functions #'deus-flatten-frame 85)
(add-hook 'server-after-make-frame-hook #'deus-flatten-frame)

(use-package spacious-padding
  :demand t
  :custom
  (spacious-padding-widths '(:internal-border-width 24 :header-line-width 0
                             :mode-line-width 0 :tab-width 0
                             :right-divider-width 1 :scroll-bar-width 0
                             :fringe-width 6))
  :config
  (spacious-padding-mode 1))

(defun deus-meow-state ()
  "Return a 3-letter label for the active Meow state, or nil outside Meow."
  (when-let* ((state (bound-and-true-p meow--current-state)))
    (pcase state
      ('normal "NOR")
      ('insert "INS")
      ('motion "MTN")
      ('keypad "KPD")
      ('beacon "BCN")
      (_ (let ((name (symbol-name state)))
           (upcase (substring name 0 (min 3 (length name)))))))))

(defun deus-tty-status (state status active)
  "Return a plain-text fallback badge for STATE and STATUS in TTY frames."
  (let* ((bg-main (or (deus-hex-color (face-background 'default nil t) 'bg-main) "#0d0e1c"))
         (bg-dim (or (modus-themes-get-color-value 'bg-dim) "#1d2235"))
         (fg-main (or (deus-hex-color (face-foreground 'default nil t) 'fg-main) "#ffffff"))
         (fg-dim (or (modus-themes-get-color-value 'fg-dim) "#989898"))
         (state-face (if active
                         `(:family ,deus-font :background ,fg-main
                           :foreground ,bg-main :weight bold)
                       `(:family ,deus-font :background ,bg-dim
                         :foreground ,fg-dim)))
         (status-face (cond ((equal status "**") '(:inherit deus-popout :weight bold))
                            (t `(:inherit deus-faded :family ,deus-font)))))
    (if state
        (concat (propertize (format " %s " state) 'face state-face)
                " "
                (propertize status 'face status-face))
      (propertize (format " %s " status) 'face state-face))))

(defun deus-modeline-badge (label)
  "Return a single squircle SVG pill showing LABEL, matching `deus-modeline-status'."
  (let* ((focused (not (eq (frame-focus-state) nil)))
         (active (and focused (eq (get-buffer-window) nano-modeline--selected-window)))
         (color (if active
                    (or (deus-hex-color (face-foreground 'default nil t) 'fg-main) "#ffffff")
                  (or (modus-themes-get-color-value 'fg-dim) "#989898"))))
    (if (display-graphic-p)
        (propertize label 'display (deus-svg-tag label color active))
      (deus-tty-status nil label active))))

(defun deus-modeline-status ()
  "Return the Meow state and buffer status (`RW', `**', `RO') in one squircle SVG pill.
When this pane and frame are selected, the left half is solid white and the
right half stays transparent glass; when unselected, both halves stay hollow."
  (let* ((state (deus-meow-state))
         (status (cond (buffer-read-only "RO") ((buffer-modified-p) "**") (t "RW")))
         (focused (not (eq (frame-focus-state) nil)))
         (active (and focused (eq (get-buffer-window) nano-modeline--selected-window)))
         (color (if active
                    (or (deus-hex-color (face-foreground 'default nil t) 'fg-main) "#ffffff")
                  (or (modus-themes-get-color-value 'fg-dim) "#989898"))))
    (cond ((not (display-graphic-p))
           (deus-tty-status state status active))
          (state
           (propertize (concat state status) 'display
                       (deus-svg-joined state status color active)))
          (t
           (propertize status 'display (deus-svg-tag status color active))))))

(defun deus-refresh-header-on-focus ()
  "Redraw header-line status pills when frame focus changes."
  (force-mode-line-update t))

(add-function :after after-focus-change-function #'deus-refresh-header-on-focus)

(defun deus-modeline-icon ()
  "Return the buffer's file-type icon and a space."
  (concat (deus-svg-icon-for-buffer 18) " "))

(defun deus-modeline-crumbs ()
  "Return the breadcrumb to the definition at point, faded."
  (let ((crumbs (and (fboundp 'breadcrumb-imenu-crumbs) (breadcrumb-imenu-crumbs))))
    (if (and crumbs (not (string-empty-p crumbs)))
        (propertize (concat (substring-no-properties crumbs) "  ")
                    'face (nano-modeline-face 'secondary))
      "")))

(defun deus-modeline-text (&optional default)
  "Install the status line for text buffers, or for every buffer with DEFAULT."
  (funcall nano-modeline-position
           '((deus-modeline-status) " "
             (deus-modeline-icon)
             (nano-modeline-buffer-name) " "
             (nano-modeline-git-info))
           '((nano-modeline-cursor-position)
             (nano-modeline-window-dedicated))
           default))

(defun deus-modeline-prog ()
  "Install the status line for code buffers."
  (funcall nano-modeline-position
           '((deus-modeline-status) " "
             (deus-modeline-icon)
             (nano-modeline-buffer-name) " "
             (nano-modeline-git-info))
           '((deus-modeline-crumbs)
             (nano-modeline-cursor-position)
             (nano-modeline-window-dedicated))))

(defun deus-modeline-org ()
  "Install the status line for Org buffers."
  (funcall nano-modeline-position
           '((deus-modeline-status) " "
             (deus-modeline-icon)
             (nano-modeline-org-buffer-name) " "
             (nano-modeline-git-info))
           '((deus-modeline-words)
             (nano-modeline-cursor-position)
             (nano-modeline-window-dedicated))))

(defun deus-modeline-pdf-page ()
  "Return the current and total page count for `pdf-view-mode'."
  (if-let* ((cur (ignore-errors (pdf-view-current-page)))
            (total (ignore-errors (pdf-cache-number-of-pages))))
      (propertize (format "Page %d/%d  " cur total)
                  'face (nano-modeline-face 'secondary))
    ""))

(defun deus-modeline-pdf ()
  "Install the status line for `pdf-view-mode' buffers."
  (funcall nano-modeline-position
           '((deus-modeline-status) " "
             (deus-modeline-icon)
             (nano-modeline-buffer-name))
           '((deus-modeline-pdf-page)
             (nano-modeline-window-dedicated))))

(defun deus-modeline-sheet-info ()
  "Return the active sheet name and workbook index for `deus-sheet-mode'."
  (if (bound-and-true-p deus-sheet-current)
      (let* ((names (bound-and-true-p deus-sheet-names))
             (idx (and names (cl-position deus-sheet-current names :test #'equal)))
             (label (if (and idx (> (length names) 1))
                        (format "%s [%d/%d]" deus-sheet-current (1+ idx) (length names))
                      deus-sheet-current)))
        (propertize label 'face (nano-modeline-face 'secondary)))
    ""))

(defun deus-modeline-sheet ()
  "Install the status line for `deus-sheet-mode' buffers."
  (funcall nano-modeline-position
           '((deus-modeline-status) " "
             (deus-modeline-icon)
             (nano-modeline-buffer-name) "  "
             (deus-modeline-sheet-info))
           '((nano-modeline-cursor-position)
             (nano-modeline-window-dedicated))))

(defun deus-modeline-org-agenda ()
  "Install the status line for `org-agenda-mode' with the squircle ORG pill."
  (add-hook 'post-command-hook #'force-mode-line-update nil t)
  (funcall nano-modeline-position
           '((deus-modeline-badge "ORG") " "
             (nano-modeline-buffer-name "Agenda"))
           '((nano-modeline-org-agenda-date) " "
             (nano-modeline-window-dedicated))))

(defun deus-modeline-org-capture ()
  "Install the status line for `org-capture-mode' with the squircle ORG pill."
  (funcall nano-modeline-position
           '((deus-modeline-badge "ORG") " "
             (nano-modeline-buffer-name "Capture") " "
             (nano-modeline-org-capture-description))
           `((lambda () (propertize "C-c C-c save · C-c C-k cancel "
                                    'face (nano-modeline-face 'secondary)))
             (nano-modeline-window-dedicated))))

(defun deus-nano-modeline-buffer-status (&optional status _padding)
  "Render `nano-modeline-buffer-status' using the transparent squircle SVG pill."
  (if status
      (deus-modeline-badge status)
    (deus-modeline-status)))

(setq-default mode-line-format nil)

(use-package nano-modeline
  :demand t
  :init
  (dolist (face '(nano-modeline-active nano-modeline-status nano-modeline--empty-face
                  nano-modeline-button-active-face nano-modeline-button-inactive-face
                  nano-modeline-button-highlight-face))
    (face-spec-set face '((t)) 'face-defface-spec))
  :custom
  (nano-modeline-position #'nano-modeline-header)
  (nano-modeline-faces
   '((header-active . (nano-modeline-active))
     (header-inactive . (nano-modeline-inactive))
     (status-RW-active . (nano-modeline-status))
     (status-RO-active . (nano-modeline-status))
     (status-**-active . (nano-modeline-status))
     (name-active . (bold))
     (primary-active . ())
     (secondary-active . (deus-faded))
     (secondary-inactive . (deus-faded))))
  :hook ((prog-mode . deus-modeline-prog)
         (text-mode . deus-modeline-text)
         (org-mode . deus-modeline-org)
         (pdf-view-mode . deus-modeline-pdf)
         (deus-sheet-mode . deus-modeline-sheet)
         (org-agenda-mode . deus-modeline-org-agenda)
         (org-capture-mode . deus-modeline-org-capture))
  :config
  (advice-add 'nano-modeline-buffer-status :override #'deus-nano-modeline-buffer-status)
  (deus-modeline-text t))

(defface deus-faded
  '((t :inherit shadow))
  "Face for secondary text: paths, annotations and hints.")

(defface deus-salient
  '((t :inherit font-lock-function-name-face))
  "Face for text that should stand out with the theme's accent.")

(defface deus-popout
  '((t :inherit error))
  "Face for text that must catch the eye.")

(defface deus-strong
  '((t :weight semibold))
  "Face for structural text such as headings.")

(defface deus-subtle
  '((t :inherit highlight))
  "Face for a background that sets an area apart.")

(defface deus-pulse
  '((t :inherit deus-subtle))
  "Face for the pulse that marks the line after a jump.")

(defvar deus-label-cache (make-hash-table :test #'equal))

(defun deus-mix-colors (color base amount)
  "Mix hex COLOR into hex BASE by AMOUNT, from 0 to 1."
  (let ((rgb (and (stringp color) (color-values-from-color-spec color)))
        (under (and (stringp base) (color-values-from-color-spec base))))
    (if (and rgb under)
        (apply #'format "#%02x%02x%02x"
               (cl-mapcar (lambda (a b) (round (/ (+ (* amount a) (* (- 1 amount) b)) 257.0)))
                          rgb under))
      color)))

(defun deus-hex-color (color fallback)
  "Return COLOR when it is a #RRGGBB hex string, else modus palette FALLBACK."
  (if (and (stringp color) (string-match-p "\\`#[[:xdigit:]]\\{6\\}\\'" color))
      color
    (and (fboundp 'modus-themes-get-color-value)
         (modus-themes-get-color-value fallback))))

(defun deus-shade (amount)
  "Return the theme's text color mixed into its background by AMOUNT."
  (deus-mix-colors
   (deus-hex-color (face-foreground 'default nil t) 'fg-main)
   (deus-hex-color (face-background 'default nil t) 'bg-main)
   amount))

(defun deus-faded-color ()
  "Return the theme's text color faded halfway into the background."
  (deus-shade 0.5))

(defun deus-svg-cached (key draw)
  "Return the image for KEY in the window's font, calling DRAW to make it."
  (let ((key (list key (window-font-width) (window-font-height) line-spacing)))
    (or (gethash key deus-label-cache)
        (puthash key (funcall draw) deus-label-cache))))

(use-package svg-lib
  :commands svg-lib-tag)

(defun deus-svg-style (color filled)
  "Return `svg-lib' style elements for a tag in COLOR, FILLED or outlined."
  (let ((page (face-background 'default nil t)))
    (list :foreground (if filled page color) :background (if filled color page)
          :stroke (if filled 0 1) :radius 4 :padding 1 :margin 0 :height 0.9
          :font-family deus-font :font-weight 500
          :font-size (round (* (/ (face-attribute 'default :height nil t) 10.0)
                               (/ (float (window-font-height)) (frame-char-height)))))))

(defun deus-svg-metrics ()
  "Return font metrics plist for status pills in the current window."
  (let* ((ch (+ (window-font-height) (or line-spacing 0)))
         (pt (* (/ (face-attribute 'default :height nil t) 10.0)
                (/ (float (window-font-height)) (frame-char-height))))
         (info (font-info (format "%s-%.1f" deus-font pt)))
         (fsize (* (aref info 2) 0.80))
         (tcw (* (aref info 11) 0.88))
         (h (max 20 (round (* ch 1.0)))))
    (list :h h :fsize fsize :tcw tcw)))

(defun deus-svg-tag (label color &optional filled font-family &rest args)
  "Return an svg tag showing LABEL in COLOR, FILLED or hollow (transparent).
Optional FONT-FAMILY overrides `deus-font'.  ARGS are forwarded to `svg-lib-tag'."
  (let ((family (or font-family deus-font)))
    (deus-svg-cached
     (list 'tag label color filled family args)
     (lambda ()
       (if args
           (apply #'svg-lib-tag label nil (append args (deus-svg-style color filled)))
         (require 'svg)
         (require 'dom)
         (let* ((m (deus-svg-metrics))
                (h (plist-get m :h))
                (fsize (plist-get m :fsize))
                (tcw (plist-get m :tcw))
                (w (max 28 (round (+ (* (length label) tcw) 14))))
                (r 5.5)
                (page (or (deus-hex-color (face-background 'default nil t) 'bg-main) "#0d0e1c"))
                (svg (svg-create (* w 2) (* h 2)
                                 :viewBox (format "0 0 %d %d" w h))))
           (if filled
               (svg-rectangle svg 0 0 w h :fill color :rx r)
             (svg-rectangle svg 0.5 0.5 (- w 1.0) (- h 1.0)
                            :fill "none" :stroke color :stroke-width 1
                            :stroke-opacity "0.75" :rx (- r 0.5)))
           (svg-text svg label
                     :font-family family
                     :font-weight (if filled 700 600)
                     :font-size (format "%.2f" fsize)
                     :letter-spacing "0.04em"
                     :text-anchor "middle"
                     :dominant-baseline "central"
                     :fill (if filled page color)
                     :x (/ w 2.0) :y (+ (/ h 2.0) 0.5))
           (svg-image svg :ascent 'center :scale 0.5 :mask 'heuristic)))))))

(defun deus-svg-dom (image)
  "Return the svg document of IMAGE."
  (with-temp-buffer
    (insert (plist-get (cdr image) :data))
    (car (xml-parse-region (point-min) (point-max)))))

(defun deus-svg-joined (left right color &optional left-filled)
  "Return one squircle pill in COLOR, transparent-hollow or filled on LEFT.
When LEFT-FILLED is non-nil, LEFT is filled and RIGHT is hollow; when nil,
both halves stay hollow with a center divider and transparent background."
  (deus-svg-cached
   (list 'joined left right color (and left-filled t))
   (lambda ()
     (require 'svg)
     (let* ((m (deus-svg-metrics))
            (h (plist-get m :h))
            (fsize (plist-get m :fsize))
            (tcw (plist-get m :tcw))
            (left-w (max 36 (round (+ (* (length left) tcw) 14))))
            (right-w (max 28 (round (+ (* (length right) tcw) 12))))
            (total-w (+ left-w right-w))
            (r 5.5)
            (page (or (deus-hex-color (face-background 'default nil t) 'bg-main) "#0d0e1c"))
            (stroke-color (if left-filled color
                            (or (modus-themes-get-color-value 'border) color)))
            (stroke-alpha (if left-filled "0.85" "0.55"))
            (svg (svg-create (* total-w 2) (* h 2)
                             :viewBox (format "0 0 %d %d" total-w h))))
       (when left-filled
         (dom-append-child
          svg
          (dom-node 'path
                    `((d . ,(format "M %g 0 H %g V %g H %g A %g %g 0 0 1 0 %g V %g A %g %g 0 0 1 %g 0 Z"
                                    r left-w h r r r (- h r) r r r r))
                      (fill . ,color)
                      (stroke . "none")))))
       (svg-rectangle svg 0.5 0.5 (- total-w 1.0) (- h 1.0)
                      :fill "none" :stroke stroke-color :stroke-width 1
                      :stroke-opacity stroke-alpha
                      :rx (- r 0.5))
       (unless left-filled
         (svg-line svg (+ left-w 0.5) 0.5 (+ left-w 0.5) (- h 0.5)
                   :stroke stroke-color :stroke-width 1 :stroke-opacity stroke-alpha))
       (svg-text svg left
                 :font-family deus-font
                 :font-weight (if left-filled 700 600)
                 :font-size (format "%.2f" fsize)
                 :letter-spacing "0.04em"
                 :text-anchor "middle"
                 :dominant-baseline "central"
                 :fill (if left-filled page color)
                 :x (/ left-w 2.0) :y (+ (/ h 2.0) 0.5))
       (svg-text svg right
                 :font-family deus-font
                 :font-weight 600
                 :font-size (format "%.2f" fsize)
                 :letter-spacing "0.04em"
                 :text-anchor "middle"
                 :dominant-baseline "central"
                 :fill color
                 :x (+ left-w (/ right-w 2.0)) :y (+ (/ h 2.0) 0.5))
       (svg-image svg :ascent 'center :scale 0.5 :mask 'heuristic)))))

(defun deus-svg-progress (text value color)
  "Return a progress bar filled to VALUE joined to a tag showing TEXT, in COLOR."
  (deus-svg-cached
   (list 'progress text value color)
   (lambda ()
     (svg-image (svg-lib-concat
                 (apply #'svg-lib-progress-bar (max value 0.1) nil
                        (append '(:width 5 :padding 2)
                                (deus-svg-style color nil)))
                 (apply #'svg-lib-tag text nil (deus-svg-style color t)))
                :ascent 'center))))

(defun deus-set-face (face &rest attributes)
  "Set ATTRIBUTES on FACE when it exists."
  (when (facep face)
    (apply #'set-face-attribute face nil attributes)))

(defun deus-reset-face (face role)
  "Clear FACE's own look and make it inherit ROLE, as NANO's `set-face' does."
  (deus-set-face face :foreground 'unspecified :background 'unspecified
                    :family 'unspecified :slant 'unspecified :weight 'unspecified
                    :height 'unspecified :underline 'unspecified :overline 'unspecified
                    :box 'unspecified :inherit role))

(defun deus-quiet-faces (&rest _)
  "Fade secondary text and keep highlights subtle."
  (let ((text (deus-hex-color (face-foreground 'default nil t) 'fg-main))
        (faded (deus-faded-color))
        (subtle (deus-shade 0.07))
        (strong (deus-shade 0.16))
        (salient (deus-hex-color (face-foreground 'link nil t) 'fg-link))
        (popout (deus-hex-color (face-foreground 'error nil t) 'err))
        (background (deus-hex-color (face-background 'default nil t) 'bg-main))
        (selection (and (fboundp 'modus-themes-get-color-value)
                        (modus-themes-get-color-value 'bg-completion)))
        (border (and (fboundp 'modus-themes-get-color-value)
                     (modus-themes-get-color-value 'border))))
    (when (and (stringp text) (stringp faded) (stringp subtle) (stringp salient))
      (clrhash deus-label-cache)
      (set-face-attribute 'deus-faded nil :inherit nil :foreground faded)
      (deus-set-face 'vertico-current :inherit nil :background selection :extend t)
      (deus-set-face 'vertico-group-title :inherit 'deus-faded :slant 'normal)
      (deus-set-face 'vertico-group-separator :inherit 'deus-faded :strike-through t)
      (dolist (face '(orderless-match-face-0 orderless-match-face-1 orderless-match-face-2
                      orderless-match-face-3 completions-common-part))
        (deus-set-face face :inherit nil :background 'unspecified
                           :foreground salient :weight 'bold))
      (dolist (face (face-list))
        (when (and (string-prefix-p "marginalia-" (symbol-name face))
                   (not (eq face 'marginalia-key)))
          (set-face-attribute face nil :inherit 'deus-faded
                              :family deus-font :foreground 'unspecified
                              :background 'unspecified :weight 'normal :slant 'normal)))
      (deus-set-face 'marginalia-key :family deus-font :inherit nil :foreground text :weight 'semibold)
      (let ((bg-main (or (modus-themes-get-color-value 'bg-main) background))
            (bg-dim (or (modus-themes-get-color-value 'bg-dim) subtle))
            (bg-inactive (or (modus-themes-get-color-value 'bg-inactive) subtle))
            (fg-dim (or (modus-themes-get-color-value 'fg-dim) faded))
            (annot (or (modus-themes-get-color-value 'blue-warmer) salient))
            (blue-cooler (or (modus-themes-get-color-value 'blue-cooler) salient))
            (blue-warmer (or (modus-themes-get-color-value 'blue-warmer) salient))
            (yellow-warmer (or (modus-themes-get-color-value 'yellow-warmer) popout))
            (cyan-cooler (or (modus-themes-get-color-value 'cyan-cooler) salient))
            (magenta-cooler (or (modus-themes-get-color-value 'magenta-cooler) salient))
            (magenta-warmer (or (modus-themes-get-color-value 'magenta-warmer) popout))
            (bg-lavender (or (modus-themes-get-color-value 'bg-lavender) selection))
            (bg-blue-intense (or (modus-themes-get-color-value 'bg-blue-intense) selection))
            (bg-blue-subtle (or (modus-themes-get-color-value 'bg-blue-subtle) selection))
            (bg-hover (or (modus-themes-get-color-value 'bg-hover) selection)))
        (deus-set-face 'fill-column-indicator :foreground bg-inactive :background 'unspecified)
        (deus-set-face 'corfu-default :family deus-font :slant 'normal
                       :background bg-dim :foreground text)
        (deus-set-face 'corfu-popupinfo :inherit 'corfu-default :family deus-font
                       :weight 'regular :slant 'normal :background bg-dim
                       :foreground text :height 1.0)
        (deus-set-face 'corfu-bar :background fg-dim)
        (deus-set-face 'corfu-annotations :inherit nil :family deus-font
                       :foreground annot :slant 'normal)
        (deus-set-face 'eldoc-box-body :family deus-font :weight 'regular :slant 'normal)
        (deus-set-face 'child-frame-border :background border)
        (deus-set-face 'deus-tty-border :foreground border)
        (deus-set-face 'which-key-key-face :family deus-font :inherit nil :foreground salient :weight 'bold)
        (deus-set-face 'which-key-separator-face :inherit 'deus-faded)
        (deus-set-face 'which-key-group-description-face :family deus-font :inherit 'deus-strong)
        (deus-set-face 'which-key-command-description-face :family deus-font :inherit nil :foreground text)
        (deus-set-face 'which-key-note-face :inherit 'deus-faded)
        (deus-set-face 'which-key-special-key-face :inherit 'deus-faded)
        (setq pdf-view-midnight-colors (cons text bg-main))
        (deus-set-face 'csv-separator-face :foreground fg-dim)
        (deus-set-face 'cursor :background text)
        (dolist (cursor-face '(meow-normal-cursor
                               meow-unknown-cursor
                               meow-insert-cursor
                               meow-beacon-cursor
                               meow-motion-cursor
                               meow-keypad-cursor))
          (deus-set-face cursor-face :background text))
        (deus-set-face 'secondary-selection :inherit nil :background bg-dim
                          :foreground 'unspecified :extend nil)
        (deus-set-face 'meow-beacon-fake-cursor :inherit nil :background magenta-cooler
                          :foreground bg-main :weight 'bold :extend nil)
        (deus-set-face 'meow-beacon-fake-selection :inherit nil :background bg-lavender
                          :foreground text :box (list :line-width '(-1 . -1) :color magenta-cooler))
        (dolist (face '(meow-position-highlight-number
                        meow-position-highlight-number-1
                        meow-position-highlight-reverse-number-1))
          (deus-set-face face :inherit nil :family deus-font
                            :background 'unspecified :box nil :height 'unspecified
                            :foreground fg-dim :weight 'regular))
        (dolist (face '(meow-position-highlight-number-2
                        meow-position-highlight-reverse-number-2
                        meow-position-highlight-number-3
                        meow-position-highlight-reverse-number-3))
          (deus-set-face face :inherit nil :family deus-font
                            :background 'unspecified :box nil :height 'unspecified
                            :foreground faded :weight 'regular))
        (deus-set-face 'meow-region-cursor-1 :inherit nil :background bg-blue-intense
                          :foreground text)
        (deus-set-face 'meow-region-cursor-2 :inherit nil :background selection
                          :foreground text)
        (deus-set-face 'meow-region-cursor-3 :inherit nil :background bg-blue-subtle
                          :foreground text)
        (deus-set-face 'meow-search-highlight :inherit nil :background bg-hover
                          :foreground 'unspecified :weight 'unspecified)
        (deus-set-face 'meow-search-indicator :inherit nil :family deus-font
                          :foreground fg-dim :weight 'regular)
        (deus-set-face 'meow-cheatsheet-highlight :inherit 'meow-cheatsheet-command
                          :foreground blue-cooler :weight 'bold)
        (deus-set-face 'meow-keypad-cannot-display :inherit 'deus-faded
                          :foreground 'unspecified)
        (deus-set-face 'avy-background-face :inherit nil :foreground faded :background 'unspecified)
        (deus-set-face 'avy-lead-face :inherit nil :family deus-font
                          :background 'unspecified :box nil :foreground salient :weight 'bold)
        (deus-set-face 'avy-lead-face-0 :inherit nil :family deus-font
                          :background 'unspecified :box nil :foreground magenta-cooler :weight 'bold)
        (deus-set-face 'avy-lead-face-1 :inherit nil :family deus-font
                          :background 'unspecified :box nil :foreground fg-dim :weight 'regular)
        (deus-set-face 'avy-lead-face-2 :inherit nil :family deus-font
                          :background 'unspecified :box nil :foreground salient :weight 'bold)
        (deus-set-face 'avy-goto-char-timer-face :inherit nil :background bg-hover
                          :foreground 'unspecified :weight 'unspecified)
        (deus-set-face 'aw-background-face :inherit nil :foreground faded :background 'unspecified)
        (deus-set-face 'aw-leading-char-face :inherit nil :family deus-font
                          :background 'unspecified :box nil :foreground salient
                          :weight 'bold :height 1.8)
        (deus-set-face 'iedit-occurrence :inherit nil :background bg-lavender
                          :foreground text :box (list :line-width '(-1 . -1) :color magenta-cooler))
        (deus-set-face 'iedit-read-only-occurrence :inherit nil :background bg-dim
                          :foreground fg-dim :box (list :line-width '(-1 . -1) :color border))
        (deus-set-face 'wgrep-face :inherit nil :background bg-blue-subtle :foreground text)
        (deus-set-face 'wgrep-file-face :inherit nil :background bg-dim :foreground blue-cooler)
        (deus-set-face 'wgrep-done-face :inherit nil
                          :foreground (or (face-foreground 'success nil t) cyan-cooler)
                          :background 'unspecified)
        (deus-set-face 'wgrep-delete-face :inherit nil
                          :foreground (or (face-foreground 'error nil t) magenta-warmer)
                          :strike-through t :background 'unspecified)
        (deus-set-face 'wgrep-reject-face :inherit nil
                          :foreground (or (face-foreground 'error nil t) magenta-warmer)
                          :weight 'bold :background 'unspecified)
        (deus-set-face 'dirvish-hl-line :inherit nil :background selection :extend t)
        (deus-set-face 'dirvish-hl-line-inactive :inherit nil :background bg-dim :extend t)
        (dolist (face '(dirvish-file-size dirvish-file-time))
          (deus-set-face face :inherit 'deus-faded :foreground 'unspecified
                         :family deus-font))
        (dolist (face '(dirvish-subtree-state
                        dirvish-subtree-guide dirvish-collapse-dir-face
                        dirvish-collapse-empty-dir-face dirvish-inactive))
          (deus-set-face face :inherit 'deus-faded :foreground 'unspecified))
        (deus-set-face 'dirvish-free-space :inherit 'deus-salient :foreground 'unspecified)
        (deus-set-face 'dirvish-media-info-heading :inherit 'deus-strong :foreground 'unspecified)
        (deus-set-face 'dirvish-vc-edited-state :inherit nil :background 'unspecified
                       :foreground (or (face-foreground 'warning nil t) yellow-warmer))
        (deus-set-face 'dirvish-vc-added-state :inherit nil :background 'unspecified
                       :foreground (or (face-foreground 'success nil t) fg-dim))
        (dolist (face '(dirvish-vc-removed-state dirvish-vc-missing-state
                        dirvish-vc-conflict-state dirvish-vc-needs-merge-face))
          (deus-set-face face :inherit nil :background 'unspecified
                         :foreground (or (face-foreground 'error nil t) popout)))
        (dolist (face '(dirvish-vc-locked-state dirvish-vc-needs-update-state))
          (deus-set-face face :inherit nil :background 'unspecified :foreground blue-cooler))
        (deus-set-face 'dirvish-vc-unregistered-face :inherit nil :background 'unspecified
                       :foreground fg-dim)
        (deus-set-face 'dirvish-media-info-property-key
                          :inherit 'deus-faded :foreground 'unspecified
                          :family deus-font :weight 'medium :slant 'normal))
      (deus-set-face 'corfu-current :inherit nil :family deus-font :slant 'normal
                         :background selection :foreground text :weight 'bold)
      (deus-set-face 'corfu-border :background border)
      (deus-set-face 'completion-preview :inherit 'deus-faded :foreground 'unspecified)
      (deus-set-face 'completion-preview-common :inherit 'deus-faded
                         :foreground 'unspecified :underline nil)
      (deus-set-face 'completion-preview-exact :inherit 'deus-faded
                         :foreground 'unspecified :underline t)
      (deus-set-face 'corfu-deprecated :inherit 'deus-faded :foreground 'unspecified
                         :strike-through t)
      (set-face-attribute 'deus-salient nil :inherit nil :foreground salient)
      (set-face-attribute 'deus-popout nil :inherit nil :foreground popout)
      (set-face-attribute 'deus-strong nil :inherit nil :family deus-bold-font
                          :foreground text :weight 'semibold)
      (set-face-attribute 'deus-subtle nil :inherit nil :background subtle)
      (deus-reset-face 'bold 'deus-strong)
      (deus-set-face 'bold :family deus-bold-font :weight 'bold)
      (deus-reset-face 'bold-italic 'deus-strong)
      (deus-set-face 'bold-italic :family deus-bold-italic-font :weight 'bold :slant 'italic)
      (deus-reset-face 'italic 'deus-faded)
      (deus-set-face 'italic :family deus-italic-font :weight 'regular :slant 'italic)
      (dolist (face '(font-lock-comment-face font-lock-comment-delimiter-face))
        (deus-set-face face :family deus-italic-font :weight 'regular :slant 'italic))
      (dolist (face '(font-lock-doc-face font-lock-doc-markup-face))
        (deus-set-face face :family deus-italic-font :weight 'regular :slant 'italic))
      (dolist (face '(org-document-title
                      org-level-1 org-level-2 org-level-3 org-level-4
                      org-level-5 org-level-6 org-level-7 org-level-8))
        (deus-set-face face :family deus-sans-font))
      (dolist (face '(outline-1 outline-2 outline-3 outline-4
                      outline-5 outline-6 outline-7 outline-8
                      markdown-header-face-1 markdown-header-face-2
                      markdown-header-face-3 markdown-header-face-4
                      markdown-header-face-5 markdown-header-face-6))
        (deus-set-face face :family deus-font))
      (dolist (face (face-list))
        (when (eq (face-attribute face :family nil) 'unspecified)
          (let* ((slant (face-attribute face :slant nil))
                 (weight (face-attribute face :weight nil))
                 (italic-p (memq slant '(italic oblique)))
                 (bold-p (memq weight '(bold semibold extrabold))))
            (cond
             ((and italic-p bold-p)
              (set-face-attribute face nil :family deus-bold-italic-font))
             (italic-p
              (set-face-attribute face nil :family deus-italic-font))
             (bold-p
              (set-face-attribute face nil :family deus-bold-font))))))
      (dolist (face '(mode-line mode-line-active mode-line-inactive))
        (face-spec-set face `((t :inherit nil :height 0.1
                                 :background ,(face-background 'default nil t)
                                 :foreground ,(face-background 'default nil t)
                                 :box nil :overline nil :underline nil))
                       'face-override-spec))
      (face-spec-set 'eglot-code-action-indicator-face `((t :foreground ,faded))
                     'face-override-spec)
      (set-face-attribute 'deus-pulse nil :background strong :extend t)
      (deus-set-face 'line-number :family deus-font)
      (face-spec-set 'line-number-current-line
                     `((t :inherit line-number :family ,deus-font
                          :foreground ,text :background unspecified
                          :weight bold))
                     'face-override-spec)
      (deus-set-face 'nano-modeline-active :inherit nil :family deus-font
                         :foreground text :background 'unspecified :box nil)
      (deus-set-face 'nano-modeline-inactive :inherit nil :family deus-font
                         :foreground faded :background 'unspecified :box nil)
      (deus-set-face 'nano-modeline-status :inherit 'bold :family deus-font
                         :foreground (face-background 'default nil t) :background faded)
      (deus-set-face 'minibuffer-prompt :inherit 'deus-faded :foreground 'unspecified
                         :weight 'normal))))

(add-hook 'after-init-hook
          (lambda ()
            (dolist (feature '(org markdown-mode nov dirvish dirvish-widgets
                               corfu corfu-popupinfo marginalia which-key eldoc-box
                               csv-mode avy ace-window iedit iedit-lib wgrep))
              (with-eval-after-load feature
                (deus-quiet-faces)))))

(add-hook 'enable-theme-functions #'deus-quiet-faces 90)
(defun deus-theme-faces ()
  "Derive faces again in a frame that can resolve the theme's colors.
That is a graphical frame when there is one.  A terminal frame shows the
terminal's own background, so it gets the theme's for the derivation."
  (if-let* ((frame (seq-find #'display-graphic-p (frame-list))))
      (with-selected-frame frame
        (run-hook-with-args 'enable-theme-functions (car custom-enabled-themes)))
    (set-face-background 'default (modus-themes-get-color-value 'bg-main) (selected-frame))
    (run-hook-with-args 'enable-theme-functions (car custom-enabled-themes))
    (deus-transparent-background)))

(add-hook 'server-after-make-frame-hook #'deus-theme-faces)
(add-hook 'after-init-hook #'deus-quiet-faces 90)
(add-hook 'tty-setup-hook #'deus-theme-faces)
(add-hook 'after-make-frame-functions
          (lambda (frame)
            (unless (display-graphic-p frame)
              (with-selected-frame frame
                (deus-theme-faces)))))

(setq modus-themes-headings '((0 . (semibold 1.4)) (1 . (semibold 1.3)) (2 . (semibold 1.15)) (t . (semibold 1.0))))
(load-theme 'modus-vivendi-tinted t)


(defun deus-transparent-background (&rest _)
  "Let a terminal's own translucency show through in text frames."
  (dolist (frame (frame-list))
    (unless (or (display-graphic-p frame)
                (equal (terminal-name (frame-terminal frame)) "initial_terminal"))
      (set-face-background 'default "unspecified-bg" frame))))

(add-hook 'enable-theme-functions #'deus-transparent-background 90)
(add-hook 'after-make-frame-functions #'deus-transparent-background 90)

(xterm-mouse-mode 1)
(setq xterm-extra-capabilities '(modifyOtherKeys getSelection setSelection)
      mouse-wheel-scroll-amount '(3 ((shift) . 1))
      mouse-wheel-progressive-speed nil)

(require 'disp-table)
(unless standard-display-table
  (setq standard-display-table (make-display-table)))
(standard-display-unicode-special-glyphs)

(defface deus-tty-border
  `((t :foreground ,(modus-themes-get-color-value 'border)))
  "Face of window dividers and child frame borders in a terminal.")

(dolist (slot '(vertical-border box-vertical box-horizontal box-down-right
                box-down-left box-up-right box-up-left))
  (set-display-table-slot standard-display-table slot
                          (make-glyph-code (glyph-char (display-table-slot standard-display-table slot))
                                           'deus-tty-border)))
(set-display-table-slot standard-display-table 'truncation (make-glyph-code ?…))
(set-display-table-slot standard-display-table 'wrap (make-glyph-code ?↩))

(use-package kkp
  :demand t
  :config
  (global-kkp-mode 1))

(setq x-gtk-resize-child-frames 'resize-mode)

(defun deus-delete-focused-child-frame (hide &optional frame &rest args)
  "Call HIDE on FRAME with ARGS, keeping Wayland focus on the parent frame."
  (let* ((frame (or frame (selected-frame)))
         (parent (and (frame-live-p frame) (frame-parent frame)))
         (focused (and parent (or (eq frame (selected-frame))
                                  (eq (frame-focus-state frame) t)))))
    (if (and focused
             (not (memq frame (list (bound-and-true-p corfu--frame)
                                    (bound-and-true-p corfu-popupinfo--frame)))))
        (let ((selected (eq frame (selected-frame)))
              (global-hooks (default-value 'delete-frame-functions)))
          (save-current-buffer
            (unwind-protect
                (progn
                  (set-default 'delete-frame-functions nil)
                  (delete-frame frame))
              (set-default 'delete-frame-functions global-hooks))
            (when (and selected (frame-live-p parent))
              (select-frame parent))))
      (apply hide frame args)
      (when (and focused (frame-live-p parent))
        (select-frame-set-input-focus parent)))))
(advice-add 'make-frame-invisible :around #'deus-delete-focused-child-frame)

(defface deus-label
  '((t :height 0.8 :width condensed :weight semibold :slant normal
       :inverse-video t))
  "Base face for keyword labels, drawn like Org's todo labels.")

(defface deus-label-todo
  '((t :inherit (font-lock-function-name-face deus-label)))
  "Label for work still to do.")

(defface deus-label-next
  '((t :inherit (font-lock-string-face deus-label)))
  "Label for work in progress.")

(defface deus-label-wait
  '((t :inherit (font-lock-keyword-face deus-label)))
  "Label for work on hold.")

(defface deus-label-fix
  '((t :inherit (error deus-label)))
  "Label for something broken.")

(defface deus-label-hack
  '((t :inherit (warning deus-label)))
  "Label for a workaround.")

(defface deus-label-note
  '((t :inherit (shadow deus-label)))
  "Label for a remark or finished work.")

(use-package hl-todo
  :hook (prog-mode . hl-todo-mode)
  :custom
  (hl-todo-keyword-faces
   '(("TODO" . deus-label-todo)
     ("NEXT" . deus-label-next)
     ("PROG" . deus-label-next)
     ("WIP" . deus-label-next)
     ("HOLD" . deus-label-wait)
     ("WAIT" . deus-label-wait)
     ("MAYBE" . deus-label-wait)
     ("TEMP" . deus-label-wait)
     ("FIXME" . deus-label-fix)
     ("BUG" . deus-label-fix)
     ("FAIL" . deus-label-fix)
     ("DEBUG" . deus-label-fix)
     ("DONT" . deus-label-fix)
     ("XXXX*" . deus-label-fix)
     ("HACK" . deus-label-hack)
     ("KLUDGE" . deus-label-hack)
     ("NOTE" . deus-label-note)
     ("OKAY" . deus-label-note)
     ("DONE" . deus-label-note))))

(defun deus-keyword-tag (keyword)
  "Return the tag for KEYWORD, colored by its `hl-todo' face."
  (let* ((entry (seq-find (lambda (entry)
                            (string-match-p (concat "\\`" (car entry) "\\'") keyword))
                          hl-todo-keyword-faces))
         (face (or (cdr entry) 'deus-label-note)))
    (deus-svg-tag keyword (face-foreground face nil t)
                  (memq face '(deus-label-todo deus-label-next deus-label-fix)))))

(defun deus-comment-keyword-tag (keyword)
  "Return the tag for comment KEYWORD, or nil outside a comment."
  (when (and (display-graphic-p)
             (save-match-data (save-excursion (nth 4 (syntax-ppss (match-beginning 1))))))
    (deus-keyword-tag keyword)))

(defun deus-svg-tags (tags)
  "Draw TAGS in this buffer with `svg-tag-mode'."
  (setq-local svg-tag-tags tags)
  (svg-tag-mode 1))

(use-package svg-tag-mode
  :commands svg-tag-mode
  :custom
  (svg-tag-action-at-point nil)
  :config
  (make-variable-buffer-local 'svg-tag--active-tags))

(add-hook 'prog-mode-hook
          (lambda ()
            (require 'hl-todo)
            (deus-svg-tags
             `((,(concat "\\_<\\(" (mapconcat #'car hl-todo-keyword-faces "\\|") "\\)\\_>")
                deus-comment-keyword-tag)))))

(unless standard-display-table
  (setq standard-display-table (make-display-table)))
(set-display-table-slot standard-display-table 'selective-display
                        (vconcat (mapcar (lambda (char) (make-glyph-code char 'shadow))
                                         " …")))

(use-package rainbow-delimiters
  :hook (prog-mode . rainbow-delimiters-mode))

(use-package indent-bars
  :hook (prog-mode . indent-bars-mode)
  :custom
  (indent-bars-treesit-support t)
  (indent-bars-no-descend-string t)
  (indent-bars-display-on-blank-lines t)
  (indent-bars-no-stipple-char ?│)
  (indent-bars-width-frac 0.15)
  (indent-bars-color '(shadow :face-bg nil :blend 0.4))
  (indent-bars-highlight-current-depth '(:face font-lock-function-name-face :blend 0.45))
  :config
  (require 'indent-bars-ts))

(use-package breadcrumb
  :commands breadcrumb-imenu-crumbs)

(defvar deus-popup-buffers
  '("\\`\\*compilation" "\\`\\*Help\\*" "\\`\\*helpful" "\\`\\*grep\\*" "\\`\\*xref\\*"
    "\\`\\*Occur\\*" "\\`\\*Flymake diagnostics" "\\`\\*eldoc" "\\`\\*Messages\\*"
    "\\`\\*Warnings\\*" "\\`\\*Backtrace\\*" "\\`\\*Compile-Log\\*" "\\`\\*Apropos\\*"
    "\\`\\*Async Shell Command\\*" "\\`\\*Shell Command Output\\*"
    "\\`\\*Embark \\(?:Export\\|Collect\\)" "\\`\\*vc-diff\\*" "\\`\\*Man ")
  "Buffers shown in the bottom popup instead of a normal window.")

(defun deus-popup-buffer-p (buffer &optional _action)
  "Return non-nil when BUFFER belongs in the bottom popup."
  (let ((name (if (bufferp buffer) (buffer-name buffer) buffer)))
    (seq-some (lambda (regexp) (string-match-p regexp name)) deus-popup-buffers)))

(add-to-list 'display-buffer-alist
             '(deus-popup-buffer-p
               (display-buffer-reuse-window display-buffer-in-side-window)
               (side . bottom) (slot . 0) (window-height . 0.3)))

(setq display-buffer-base-action '((display-buffer-reuse-window display-buffer-same-window))
      switch-to-buffer-obey-display-actions t
      help-window-select t)

(defun deus-close-popups ()
  "Close the bottom popup; return non-nil when one was open."
  (interactive)
  (let ((popups (seq-filter (lambda (window) (eq (window-parameter window 'window-side) 'bottom))
                            (window-list nil 'never))))
    (mapc #'delete-window popups)
    popups))

(use-package pulsar
  :demand t
  :custom
  (pulsar-pulse t)
  (pulsar-delay 0.04)
  (pulsar-iterations 8)
  (pulsar-face 'deus-pulse)
  :config
  (dolist (command '(ace-window avy-goto-char-timer avy-goto-line avy-resume
                     windmove-left windmove-right windmove-up windmove-down
                     other-window deus-window-previous
                     better-jumper-jump-backward better-jumper-jump-forward
                     goto-last-change
                     xref-find-definitions xref-go-back consult-line
                     consult-imenu consult-ripgrep))
    (add-to-list 'pulsar-pulse-functions command))
  (pulsar-global-mode 1))

(use-package ligature
  :demand t
  :config
  (let ((lilex-stylistics
         `(("$" ,(rx (? ">")))
           ("¢" "")
           ("(" ,(rx (? "*")))
           (")" "")
           ("#" ,(rx (? (or "###" "##" "{" "[" "(" "?" "!" ":" "=" "_(" "_"))))))
        (code-ligatures
         `("<--" "<---" "<<-" "<-" "->" "-->" "--->" "->>" "-<" ">-" "-<<" ">>-"
           "<==" "<===" "<<=" "<=" "=>" "==>" "===>" "=>>" "=<" ">=" "=<<" ">>="
           "<=>" "<==>" "<->" "<-->" "==" "===" "!=" "!==" "=/=" "=!=" "::" ":::"
           ":=" "=:" ":>" "<:" "..." ".." "..<" ".=" "&&" "||" "|>" "<|" "<|>"
           "||>" "<||" "//" "///" "/*" "*/" "/**" "++" "+++" "--" "---" "<>" "</"
           "/>" "</>" "<<" ">>" "<<<" ">>>" "{{" "}}" "[|" "|]" ";;" "~~" "~>" "<~"
           "~-" "-~" "??" "?." "?:" "!!" "%%" "|-" "-|" "\\\\" "<!--"
           "www" "***" "**" "*)" "=~" "!~" "<$>"
           ("0" "x[0-9A-Fa-f]")
           ("_" ,(rx (or "_(" "_" "|_")))
           ("$" ,(rx (? ">")))
           ("¢" "")
           ("(" ,(rx (? "*")))
           (")" "")
           ("#" ,(rx (? (or "###" "##" "{" "[" "(" "?" "!" ":" "=" "_(" "_")))))))
    (ligature-set-ligatures 'prog-mode code-ligatures)
    (ligature-set-ligatures 'text-mode lilex-stylistics))
  (global-ligature-mode 1))

(setq scroll-margin 8
      scroll-conservatively 101
      scroll-preserve-screen-position t
      auto-window-vscroll nil
      fast-but-imprecise-scrolling t
      redisplay-skip-fontification-on-input t)

(defun deus-free-scroll ()
  "Let point reach every line of this buffer's window."
  (setq-local scroll-margin 0))

(dolist (hook '(ghostel-mode-hook minibuffer-setup-hook
                pdf-view-mode-hook nov-mode-hook sqlite-mode-hook))
  (add-hook hook #'deus-free-scroll))

(add-hook 'pdf-view-mode-hook (lambda () (setq-local line-spacing 0)))

(use-package ultra-scroll
  :demand t
  :config
  (ultra-scroll-mode 1))

(use-package pixel-scroll
  :demand t
  :custom
  (pixel-scroll-precision-interpolate-page t)
  (pixel-scroll-precision-interpolation-total-time 0.18)
  :bind (([remap scroll-up-command] . pixel-scroll-interpolate-down)
         ([remap scroll-down-command] . pixel-scroll-interpolate-up)))
