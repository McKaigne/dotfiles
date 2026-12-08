;;; ui.el -*- lexical-binding: t -*-

(add-to-list 'default-frame-alist `(alpha-background . ,nixmacs-glass))
(add-to-list 'default-frame-alist '(borders-respect-alpha-background . t))
(set-fringe-mode '(6 . 0))

(set-face-attribute 'default nil :family nixmacs-font :weight 'regular)
(dolist (face '(fixed-pitch fixed-pitch-serif variable-pitch))
  (set-face-attribute face nil :family nixmacs-font))
(setq face-font-rescale-alist `((,nixmacs-unicode-font . 1.14) (,(concat nixmacs-icon-font "-") . 0.86)))

(defun nixmacs-fontsets (&optional frame)
  "Fill glyphs Roboto Mono lacks from the unicode, icon and emoji fonts on FRAME."
  (when (display-graphic-p frame)
    (set-fontset-font t 'unicode (font-spec :family nixmacs-unicode-font) frame 'prepend)
    (set-fontset-font t '(#xe000 . #xffdd) (font-spec :family nixmacs-icon-font) frame 'prepend)
    (set-fontset-font t '(#xf0000 . #xfffff) (font-spec :family nixmacs-icon-font) frame 'prepend)
    (set-fontset-font t '(#x2800 . #x28ff) (font-spec :family (concat nixmacs-icon-font " Mono"))
                      frame 'prepend)
    (set-fontset-font t 'emoji (font-spec :family "Noto Color Emoji") frame 'prepend)))

(add-hook 'after-make-frame-functions #'nixmacs-fontsets)
(nixmacs-fontsets)

(use-package nerd-icons
  :demand t
  :custom
  (nerd-icons-font-family nixmacs-icon-font))

(defvar nixmacs-nerd-icons-colors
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

(defun nixmacs-nerd-icons-faces (&rest _)
  "Paint nerd-icons' colour faces with the matching Modus colours."
  (when (fboundp 'modus-themes-get-color-value)
    (pcase-dolist (`(,name . ,color) nixmacs-nerd-icons-colors)
      (when-let* ((face (intern-soft (format "nerd-icons-%s" name)))
                  ((facep face)))
        (set-face-attribute face nil :foreground (modus-themes-get-color-value color))))))

(add-hook 'enable-theme-functions #'nixmacs-nerd-icons-faces 90)

(defvar nixmacs-flat-faces
  '(header-line header-line-inactive tab-bar tab-bar-tab tab-bar-tab-inactive tab-line tab-line-tab
    tab-line-tab-active tab-line-tab-inactive tab-line-tab-current))

(defun nixmacs-flatten-frame (&rest _)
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
      (dolist (face nixmacs-flat-faces)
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

(add-hook 'enable-theme-functions #'nixmacs-flatten-frame 85)
(add-hook 'server-after-make-frame-hook #'nixmacs-flatten-frame)

(use-package spacious-padding
  :demand t
  :custom
  (spacious-padding-widths '(:internal-border-width 24 :header-line-width 0
                             :mode-line-width 0 :tab-width 0
                             :right-divider-width 1 :scroll-bar-width 0
                             :fringe-width 6))
  :config
  (spacious-padding-mode 1))

(defun nixmacs-meow-state ()
  "Return the Meow state as a status label, or nil outside Meow."
  (when (bound-and-true-p meow--current-state)
    (upcase (symbol-name meow--current-state))))

(defun nixmacs-tty-status (state status active)
  "Return a styled two-part badge showing Meow STATE and buffer STATUS in TTY."
  (let* ((bg-main (or (modus-themes-get-color-value 'bg-main) "#000000"))
         (bg-dim (or (modus-themes-get-color-value 'bg-dim) "#1e1e1e"))
         (bg-active (or (modus-themes-get-color-value 'bg-active) "#535353"))
         (fg-main (or (modus-themes-get-color-value 'fg-main) "#ffffff"))
         (fg-dim (or (modus-themes-get-color-value 'fg-dim) "#989898"))
         (salient (or (face-foreground 'nixmacs-salient nil t) fg-main))
         (popout (or (face-foreground 'nixmacs-popout nil t) fg-main))
         (state-face
          (cond ((not active) `(:background ,bg-dim :foreground ,fg-dim))
                ((equal state "INSERT") `(:background ,salient :foreground ,bg-main :weight bold))
                ((equal state "BEACON") `(:background ,popout :foreground ,bg-main :weight bold))
                ((member state '("MOTION" "KEYPAD")) `(:background ,bg-active :foreground ,fg-main :weight bold))
                (t `(:background ,fg-main :foreground ,bg-main :weight bold))))
         (status-face
          (cond ((equal status "**") '(:inherit nixmacs-popout :weight bold))
                (t 'nixmacs-faded))))
    (concat (propertize (format " %s " (or state status)) 'face state-face)
            (if state
                (propertize (format " %s " status) 'face status-face)
              ""))))

(defun nixmacs-modeline-status ()
  "Return the Meow state and the buffer status in one rounded svg pill."
  (let* ((state (nixmacs-meow-state))
         (status (cond (buffer-read-only "RO") ((buffer-modified-p) "**") (t "RW")))
         (active (eq (get-buffer-window) nano-modeline--selected-window))
         (color (if active (face-foreground 'default nil t) (nixmacs-faded-color)))
         (filled (and active (not buffer-read-only))))
    (cond ((not (and (display-graphic-p) (stringp color)))
           (nixmacs-tty-status state status active))
          ((and state filled)
           (propertize (concat state status) 'display
                       (nixmacs-svg-joined state status color)))
          (t (let ((label (if state (concat state "│" status) status)))
               (propertize label 'display (nixmacs-svg-tag label color filled)))))))

(defun nixmacs-modeline-icon ()
  "Return the buffer's file-type icon and a space."
  (concat (nerd-icons-icon-for-buffer) " "))

(defun nixmacs-modeline-crumbs ()
  "Return the breadcrumb to the definition at point, faded."
  (let ((crumbs (and (fboundp 'breadcrumb-imenu-crumbs) (breadcrumb-imenu-crumbs))))
    (if (and crumbs (not (string-empty-p crumbs)))
        (propertize (concat (substring-no-properties crumbs) "  ")
                    'face (nano-modeline-face 'secondary))
      "")))

(defun nixmacs-modeline-text (&optional default)
  "Install the status line for text buffers, or for every buffer with DEFAULT."
  (funcall nano-modeline-position
           '((nixmacs-modeline-status) " "
             (nixmacs-modeline-icon)
             (nano-modeline-buffer-name) " "
             (nano-modeline-git-info))
           '((nano-modeline-cursor-position)
             (nano-modeline-window-dedicated))
           default))

(defun nixmacs-modeline-prog ()
  "Install the status line for code buffers."
  (funcall nano-modeline-position
           '((nixmacs-modeline-status) " "
             (nixmacs-modeline-icon)
             (nano-modeline-buffer-name) " "
             (nano-modeline-git-info))
           '((nixmacs-modeline-crumbs)
             (nano-modeline-cursor-position)
             (nano-modeline-window-dedicated))))

(defun nixmacs-modeline-org ()
  "Install the status line for Org buffers."
  (funcall nano-modeline-position
           '((nixmacs-modeline-status) " "
             (nixmacs-modeline-icon)
             (nano-modeline-org-buffer-name) " "
             (nano-modeline-git-info))
           '((nixmacs-modeline-words)
             (nano-modeline-cursor-position)
             (nano-modeline-window-dedicated))))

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
     (secondary-active . (nixmacs-faded))
     (secondary-inactive . (nixmacs-faded))))
  :hook ((prog-mode . nixmacs-modeline-prog)
         (text-mode . nixmacs-modeline-text)
         (org-mode . nixmacs-modeline-org)
         (org-agenda-mode . nano-modeline-org-agenda-mode)
         (org-capture-mode . nano-modeline-org-capture-mode))
  :config
  (nixmacs-modeline-text t))

(defface nixmacs-faded
  '((t :inherit shadow))
  "Face for secondary text: paths, annotations and hints.")

(defface nixmacs-salient
  '((t :inherit font-lock-function-name-face))
  "Face for text that should stand out with the theme's accent.")

(defface nixmacs-popout
  '((t :inherit error))
  "Face for text that must catch the eye.")

(defface nixmacs-strong
  '((t :weight semibold))
  "Face for structural text such as headings.")

(defface nixmacs-subtle
  '((t :inherit highlight))
  "Face for a background that sets an area apart.")

(defface nixmacs-pulse
  '((t :inherit nixmacs-subtle))
  "Face for the pulse that marks the line after a jump.")

(defvar nixmacs-label-cache (make-hash-table :test #'equal))

(defun nixmacs-mix-colors (color base amount)
  "Mix hex COLOR into hex BASE by AMOUNT, from 0 to 1."
  (let ((rgb (and (stringp color) (color-values-from-color-spec color)))
        (under (and (stringp base) (color-values-from-color-spec base))))
    (if (and rgb under)
        (apply #'format "#%02x%02x%02x"
               (cl-mapcar (lambda (a b) (round (/ (+ (* amount a) (* (- 1 amount) b)) 257.0)))
                          rgb under))
      color)))

(defun nixmacs-hex-color (color fallback)
  "Return COLOR when it is a #RRGGBB hex string, else modus palette FALLBACK."
  (if (and (stringp color) (string-match-p "\\`#[[:xdigit:]]\\{6\\}\\'" color))
      color
    (and (fboundp 'modus-themes-get-color-value)
         (modus-themes-get-color-value fallback))))

(defun nixmacs-shade (amount)
  "Return the theme's text color mixed into its background by AMOUNT."
  (nixmacs-mix-colors
   (nixmacs-hex-color (face-foreground 'default nil t) 'fg-main)
   (nixmacs-hex-color (face-background 'default nil t) 'bg-main)
   amount))

(defun nixmacs-faded-color ()
  "Return the theme's text color faded halfway into the background."
  (nixmacs-shade 0.5))

(defun nixmacs-svg-cached (key draw)
  "Return the image for KEY in the window's font, calling DRAW to make it."
  (let ((key (list key (window-font-width) (window-font-height) line-spacing)))
    (or (gethash key nixmacs-label-cache)
        (puthash key (funcall draw) nixmacs-label-cache))))

(use-package svg-lib
  :demand t)

(defun nixmacs-svg-style (color filled)
  "Return `svg-lib' style elements for a tag in COLOR, FILLED or outlined."
  (let ((page (face-background 'default nil t)))
    (list :foreground (if filled page color) :background (if filled color page)
          :stroke (if filled 0 1) :radius 4 :padding 1 :margin 0 :height 0.9
          :font-family nixmacs-font :font-weight 500
          :font-size (round (* (/ (face-attribute 'default :height nil t) 10.0)
                               (/ (float (window-font-height)) (frame-char-height)))))))

(defun nixmacs-svg-tag (label color &optional filled &rest args)
  "Return an `svg-lib' tag showing LABEL in COLOR, FILLED or outlined.
ARGS are more `svg-lib-tag' style elements, such as :crop-left."
  (nixmacs-svg-cached (list 'tag label color filled args)
                      (lambda ()
                        (apply #'svg-lib-tag label nil
                               (append args (nixmacs-svg-style color filled))))))

(defun nixmacs-svg-dom (image)
  "Return the svg document of IMAGE."
  (with-temp-buffer
    (insert (plist-get (cdr image) :data))
    (car (xml-parse-region (point-min) (point-max)))))

(defun nixmacs-svg-joined (left right color)
  "Return one pill in COLOR, filled behind LEFT and outlined around RIGHT.
Each half is nested as its own svg, which clips what `svg-lib' draws past
a cropped edge."
  (nixmacs-svg-cached
   (list 'joined left right color)
   (lambda ()
     (let* ((filled (nixmacs-svg-dom (apply #'svg-lib-tag left nil :crop-right t
                                            (nixmacs-svg-style color t))))
            (outlined (nixmacs-svg-dom (apply #'svg-lib-tag right nil :crop-left t
                                              (nixmacs-svg-style color nil))))
            (width (string-to-number (dom-attr filled 'width)))
            (svg (svg-create (+ width (string-to-number (dom-attr outlined 'width)))
                             (string-to-number (dom-attr filled 'height)))))
       (dom-set-attribute outlined 'x (number-to-string width))
       (dom-append-child svg filled)
       (dom-append-child svg outlined)
       (svg-image svg :ascent 'center)))))

(defun nixmacs-svg-progress (text value color)
  "Return a progress bar filled to VALUE joined to a tag showing TEXT, in COLOR."
  (nixmacs-svg-cached
   (list 'progress text value color)
   (lambda ()
     (svg-image (svg-lib-concat
                 (apply #'svg-lib-progress-bar (max value 0.1) nil
                        (append '(:width 5 :padding 2)
                                (nixmacs-svg-style color nil)))
                 (apply #'svg-lib-tag text nil (nixmacs-svg-style color t)))
                :ascent 'center))))

(defun nixmacs-set-face (face &rest attributes)
  "Set ATTRIBUTES on FACE when it exists."
  (when (facep face)
    (apply #'set-face-attribute face nil attributes)))

(defun nixmacs-reset-face (face role)
  "Clear FACE's own look and make it inherit ROLE, as NANO's `set-face' does."
  (nixmacs-set-face face :foreground 'unspecified :background 'unspecified
                    :family 'unspecified :slant 'unspecified :weight 'unspecified
                    :height 'unspecified :underline 'unspecified :overline 'unspecified
                    :box 'unspecified :inherit role))

(defun nixmacs-quiet-faces (&rest _)
  "Fade secondary text and keep highlights subtle."
  (let ((text (nixmacs-hex-color (face-foreground 'default nil t) 'fg-main))
        (faded (nixmacs-faded-color))
        (subtle (nixmacs-shade 0.07))
        (strong (nixmacs-shade 0.16))
        (salient (nixmacs-hex-color (face-foreground 'link nil t) 'fg-link))
        (popout (nixmacs-hex-color (face-foreground 'error nil t) 'err))
        (background (nixmacs-hex-color (face-background 'default nil t) 'bg-main))
        (selection (and (fboundp 'modus-themes-get-color-value)
                        (modus-themes-get-color-value 'bg-completion)))
        (border (and (fboundp 'modus-themes-get-color-value)
                     (modus-themes-get-color-value 'border))))
    (when (and (stringp text) (stringp faded) (stringp subtle) (stringp salient))
      (clrhash nixmacs-label-cache)
      (set-face-attribute 'nixmacs-faded nil :inherit nil :foreground faded)
      (nixmacs-set-face 'vertico-current :inherit nil :background selection :extend t)
      (nixmacs-set-face 'vertico-group-title :inherit 'nixmacs-faded :slant 'normal)
      (nixmacs-set-face 'vertico-group-separator :inherit 'nixmacs-faded :strike-through t)
      (dolist (face '(orderless-match-face-0 orderless-match-face-1 orderless-match-face-2
                      orderless-match-face-3 completions-common-part))
        (nixmacs-set-face face :inherit nil :background 'unspecified
                           :foreground salient :weight 'bold))
      (dolist (face (face-list))
        (when (and (string-prefix-p "marginalia-" (symbol-name face))
                   (not (eq face 'marginalia-key)))
          (set-face-attribute face nil :inherit 'nixmacs-faded :foreground 'unspecified
                              :background 'unspecified :weight 'normal :slant 'normal)))
      (nixmacs-set-face 'marginalia-key :inherit nil :foreground text :weight 'semibold)
      (let ((bg-main (or (modus-themes-get-color-value 'bg-main) background))
            (bg-dim (or (modus-themes-get-color-value 'bg-dim) subtle)))
        (nixmacs-set-face 'corfu-default :background bg-main :foreground text)
        (nixmacs-set-face 'corfu-popupinfo :inherit 'corfu-default :background bg-dim :foreground text)
        (nixmacs-set-face 'child-frame-border :background border)
        (nixmacs-set-face 'nixmacs-tty-border :foreground border))
      (nixmacs-set-face 'corfu-current :inherit nil :background selection
                         :foreground text :weight 'semibold)
      (nixmacs-set-face 'corfu-border :background border)
      (nixmacs-set-face 'corfu-bar :background salient)
      (nixmacs-set-face 'completion-preview :inherit 'nixmacs-faded :foreground 'unspecified)
      (nixmacs-set-face 'completion-preview-common :inherit 'nixmacs-faded
                         :foreground 'unspecified :underline nil)
      (nixmacs-set-face 'completion-preview-exact :inherit 'nixmacs-faded
                         :foreground 'unspecified :underline t)
      (nixmacs-set-face 'corfu-annotations :inherit 'nixmacs-faded :foreground 'unspecified)
      (nixmacs-set-face 'corfu-deprecated :inherit 'nixmacs-faded :foreground 'unspecified
                         :strike-through t)
      (set-face-attribute 'nixmacs-salient nil :inherit nil :foreground salient)
      (set-face-attribute 'nixmacs-popout nil :inherit nil :foreground popout)
      (set-face-attribute 'nixmacs-strong nil :inherit nil :foreground text
                          :weight 'semibold)
      (set-face-attribute 'nixmacs-subtle nil :inherit nil :background subtle)
      (nixmacs-reset-face 'bold 'nixmacs-strong)
      (nixmacs-set-face 'bold :weight 'medium)
      (nixmacs-reset-face 'bold-italic 'nixmacs-strong)
      (nixmacs-set-face 'bold-italic :family nixmacs-italic-font :weight 'semibold :slant 'italic)
      (nixmacs-reset-face 'italic 'nixmacs-faded)
      (nixmacs-set-face 'italic :family nixmacs-italic-font :weight 'medium :slant 'italic)
      (dolist (face (face-list))
        (when (and (eq (face-attribute face :slant nil) 'italic)
                   (eq (face-attribute face :family nil) 'unspecified))
          (set-face-attribute face nil :family nixmacs-italic-font)
          (when (eq (face-attribute face :weight nil) 'unspecified)
            (set-face-attribute face nil :weight 'medium))))
      (dolist (face '(mode-line mode-line-active mode-line-inactive))
        (face-spec-set face `((t :inherit nil :height 0.1
                                 :background ,(face-background 'default nil t)
                                 :foreground ,(face-background 'default nil t)
                                 :box nil :overline nil :underline nil))
                       'face-override-spec))
      (face-spec-set 'eglot-code-action-indicator-face `((t :foreground ,faded))
                     'face-override-spec)
      (set-face-attribute 'nixmacs-pulse nil :background strong :extend t)
      (face-spec-set 'line-number-current-line
                     `((t :inherit line-number :foreground ,text :background unspecified
                          :weight bold))
                     'face-override-spec)
      (nixmacs-set-face 'nano-modeline-active :inherit nil :foreground text
                         :background 'unspecified :box nil)
      (nixmacs-set-face 'nano-modeline-inactive :inherit nil :foreground faded
                         :background 'unspecified :box nil)
      (nixmacs-set-face 'nano-modeline-status :inherit 'bold :foreground
                         (face-background 'default nil t) :background faded)
      (nixmacs-set-face 'minibuffer-prompt :inherit 'nixmacs-faded :foreground 'unspecified
                         :weight 'normal))))

(add-hook 'enable-theme-functions #'nixmacs-quiet-faces 90)
(defun nixmacs-theme-faces ()
  "Derive faces again in a frame that can resolve the theme's colors.
That is a graphical frame when there is one.  A terminal frame shows the
terminal's own background, so it gets the theme's for the derivation."
  (if-let* ((frame (seq-find #'display-graphic-p (frame-list))))
      (with-selected-frame frame
        (run-hook-with-args 'enable-theme-functions (car custom-enabled-themes)))
    (set-face-background 'default (modus-themes-get-color-value 'bg-main) (selected-frame))
    (run-hook-with-args 'enable-theme-functions (car custom-enabled-themes))
    (nixmacs-transparent-background)))

(add-hook 'server-after-make-frame-hook #'nixmacs-theme-faces)
(add-hook 'after-init-hook #'nixmacs-quiet-faces 90)
(add-hook 'tty-setup-hook #'nixmacs-theme-faces)
(add-hook 'after-make-frame-functions
          (lambda (frame)
            (unless (display-graphic-p frame)
              (with-selected-frame frame
                (nixmacs-theme-faces)))))

(setq modus-themes-headings '((0 . (semibold 1.4)) (1 . (semibold 1.3)) (2 . (semibold 1.15)) (t . (semibold 1.0))))
(load-theme 'modus-vivendi t)


(defun nixmacs-transparent-background (&rest _)
  "Let a terminal's own translucency show through in text frames."
  (dolist (frame (frame-list))
    (unless (display-graphic-p frame)
      (set-face-background 'default "unspecified-bg" frame))))

(add-hook 'enable-theme-functions #'nixmacs-transparent-background 90)
(add-hook 'after-make-frame-functions #'nixmacs-transparent-background 90)

(xterm-mouse-mode 1)
(setq xterm-extra-capabilities '(modifyOtherKeys getSelection setSelection)
      mouse-wheel-scroll-amount '(3 ((shift) . 1))
      mouse-wheel-progressive-speed nil)

(require 'disp-table)
(unless standard-display-table
  (setq standard-display-table (make-display-table)))
(standard-display-unicode-special-glyphs)

(defface nixmacs-tty-border
  `((t :foreground ,(modus-themes-get-color-value 'border)))
  "Face of window dividers and child frame borders in a terminal.")

(dolist (slot '(vertical-border box-vertical box-horizontal box-down-right
                box-down-left box-up-right box-up-left))
  (set-display-table-slot standard-display-table slot
                          (make-glyph-code (glyph-char (display-table-slot standard-display-table slot))
                                           'nixmacs-tty-border)))
(set-display-table-slot standard-display-table 'truncation (make-glyph-code ?…))
(set-display-table-slot standard-display-table 'wrap (make-glyph-code ?↩))

(use-package kkp
  :demand t
  :config
  (global-kkp-mode 1))

(defun nixmacs-delete-focused-child-frame (hide &optional frame &rest args)
  "Call HIDE on FRAME with ARGS, or delete FRAME when it is a focused child."
  (let ((frame (or frame (selected-frame))))
    (if-let* (((frame-live-p frame))
              (parent (frame-parent frame))
              ((or (eq frame (selected-frame))
                   (eq (frame-focus-state frame) t))))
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
      (apply hide frame args))))
(advice-add 'make-frame-invisible :around #'nixmacs-delete-focused-child-frame)

(defface nixmacs-label
  '((t :height 0.8 :width condensed :weight semibold :slant normal
       :inverse-video t))
  "Base face for keyword labels, drawn like Org's todo labels.")

(defface nixmacs-label-todo
  '((t :inherit (font-lock-function-name-face nixmacs-label)))
  "Label for work still to do.")

(defface nixmacs-label-next
  '((t :inherit (font-lock-string-face nixmacs-label)))
  "Label for work in progress.")

(defface nixmacs-label-wait
  '((t :inherit (font-lock-keyword-face nixmacs-label)))
  "Label for work on hold.")

(defface nixmacs-label-fix
  '((t :inherit (error nixmacs-label)))
  "Label for something broken.")

(defface nixmacs-label-hack
  '((t :inherit (warning nixmacs-label)))
  "Label for a workaround.")

(defface nixmacs-label-note
  '((t :inherit (shadow nixmacs-label)))
  "Label for a remark or finished work.")

(use-package hl-todo
  :hook (prog-mode . hl-todo-mode)
  :custom
  (hl-todo-keyword-faces
   '(("TODO" . nixmacs-label-todo)
     ("NEXT" . nixmacs-label-next)
     ("PROG" . nixmacs-label-next)
     ("WIP" . nixmacs-label-next)
     ("HOLD" . nixmacs-label-wait)
     ("WAIT" . nixmacs-label-wait)
     ("MAYBE" . nixmacs-label-wait)
     ("TEMP" . nixmacs-label-wait)
     ("FIXME" . nixmacs-label-fix)
     ("BUG" . nixmacs-label-fix)
     ("FAIL" . nixmacs-label-fix)
     ("DEBUG" . nixmacs-label-fix)
     ("DONT" . nixmacs-label-fix)
     ("XXXX*" . nixmacs-label-fix)
     ("HACK" . nixmacs-label-hack)
     ("KLUDGE" . nixmacs-label-hack)
     ("NOTE" . nixmacs-label-note)
     ("OKAY" . nixmacs-label-note)
     ("DONE" . nixmacs-label-note))))

(defun nixmacs-keyword-tag (keyword)
  "Return the tag for KEYWORD, colored by its `hl-todo' face."
  (let* ((entry (seq-find (lambda (entry)
                            (string-match-p (concat "\\`" (car entry) "\\'") keyword))
                          hl-todo-keyword-faces))
         (face (or (cdr entry) 'nixmacs-label-note)))
    (nixmacs-svg-tag keyword (face-foreground face nil t)
                     (memq face '(nixmacs-label-todo nixmacs-label-next nixmacs-label-fix)))))

(defun nixmacs-comment-keyword-tag (keyword)
  "Return the tag for comment KEYWORD, or nil outside a comment."
  (when (and (display-graphic-p)
             (save-match-data (save-excursion (nth 4 (syntax-ppss (match-beginning 1))))))
    (nixmacs-keyword-tag keyword)))

(defun nixmacs-svg-tags (tags)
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
            (nixmacs-svg-tags
             `((,(concat "\\_<\\(" (mapconcat #'car hl-todo-keyword-faces "\\|") "\\)\\_>")
                nixmacs-comment-keyword-tag)))))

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
  (indent-bars-highlight-current-depth '(:face font-lock-function-name-face :blend 0.45)))

(use-package breadcrumb
  :commands breadcrumb-imenu-crumbs)

(defvar nixmacs-popup-buffers
  '("\\`\\*compilation" "\\`\\*Help\\*" "\\`\\*helpful" "\\`\\*grep\\*" "\\`\\*xref\\*"
    "\\`\\*Occur\\*" "\\`\\*Flymake diagnostics" "\\`\\*eldoc" "\\`\\*Messages\\*"
    "\\`\\*Warnings\\*" "\\`\\*Backtrace\\*" "\\`\\*Compile-Log\\*" "\\`\\*Apropos\\*"
    "\\`\\*Async Shell Command\\*" "\\`\\*Shell Command Output\\*"
    "\\`\\*Embark \\(?:Export\\|Collect\\)" "\\`\\*vc-diff\\*" "\\`\\*Man ")
  "Buffers shown in the bottom popup instead of a normal window.")

(defun nixmacs-popup-buffer-p (buffer &optional _action)
  "Return non-nil when BUFFER belongs in the bottom popup."
  (let ((name (if (bufferp buffer) (buffer-name buffer) buffer)))
    (seq-some (lambda (regexp) (string-match-p regexp name)) nixmacs-popup-buffers)))

(add-to-list 'display-buffer-alist
             '(nixmacs-popup-buffer-p
               (display-buffer-reuse-window display-buffer-in-side-window)
               (side . bottom) (slot . 0) (window-height . 0.3)))

(setq display-buffer-base-action '((display-buffer-reuse-window display-buffer-same-window))
      switch-to-buffer-obey-display-actions t
      help-window-select t)

(defun nixmacs-close-popups ()
  "Close the bottom popup; return non-nil when one was open."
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
  (pulsar-face 'nixmacs-pulse)
  :config
  (dolist (command '(ace-window avy-goto-char-timer avy-goto-line
                     windmove-left windmove-right windmove-up windmove-down
                     other-window nixmacs-window-previous
                     xref-find-definitions xref-go-back consult-line
                     consult-imenu consult-ripgrep))
    (add-to-list 'pulsar-pulse-functions command))
  (pulsar-global-mode 1))

(use-package ligature
  :demand t
  :config
  (ligature-set-ligatures
   'prog-mode
   '("<--" "<---" "<<-" "<-" "->" "-->" "--->" "->>" "-<" ">-" "-<<" ">>-"
     "<==" "<===" "<<=" "<=" "=>" "==>" "===>" "=>>" "=<" ">=" "=<<" ">>="
     "<=>" "<==>" "<->" "<-->" "==" "===" "!=" "!==" "=/=" "=!=" "::" ":::"
     ":=" "=:" ":>" "<:" "..." ".." "..<" ".=" "&&" "||" "|>" "<|" "<|>"
     "||>" "<||" "//" "///" "/*" "*/" "/**" "++" "+++" "--" "---" "<>" "</"
     "/>" "</>" "<<" ">>" "<<<" ">>>" "##" "###" "####" "#{" "#[" "#(" "#?"
     "#!" "#:" "#=" "#_" "#_(" "{{" "}}" "[|" "|]" ";;" "~~" "~>" "<~" "~-"
     "-~" "??" "?." "?:" "!!" "%%" "__" "_|_" "|-" "-|" "\\\\" "0x"))
  (global-ligature-mode 1))

(setq scroll-margin 8
      scroll-conservatively 101
      scroll-preserve-screen-position t)

(defun nixmacs-free-scroll ()
  "Let point reach every line of this buffer's window."
  (setq-local scroll-margin 0))

(dolist (hook '(ghostel-mode-hook minibuffer-setup-hook))
  (add-hook hook #'nixmacs-free-scroll))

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
