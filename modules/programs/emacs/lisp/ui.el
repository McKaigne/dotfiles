;;; ui.el -*- lexical-binding: t -*-

(add-to-list 'default-frame-alist `(alpha-background . ,my-glass))
(add-to-list 'default-frame-alist '(borders-respect-alpha-background . t))
(defconst my-popup-alpha 92
  "Background opacity percentage for floating popups and child frames.")
(set-fringe-mode '(6 . 6))
(setq-default line-spacing 0.05)
(setq x-underline-at-descent-line t
      underline-minimum-offset 2)

(defun my-prose-line-spacing ()
  "Use editorial leading (~1.50x em) in long-form prose and documentation."
  (setq-local line-spacing 0.12))

(dolist (hook '(org-mode-hook markdown-mode-hook nov-mode-hook
                help-mode-hook helpful-mode-hook devdocs-mode-hook
                Info-mode-hook Man-mode-hook))
  (add-hook hook #'my-prose-line-spacing))

(defun my-dense-line-spacing ()
  "Use Lilex's natural leading (~1.36x em) in scannable lists, tables, and prompts."
  (setq-local line-spacing 0))

(dolist (hook '(dired-mode-hook csv-mode-hook my-sheet-mode-hook
                sqlite-mode-hook minibuffer-setup-hook))
  (add-hook hook #'my-dense-line-spacing))

(set-face-attribute 'default nil :family my-font :weight 'regular)
(set-face-attribute 'fixed-pitch nil :family my-font)
(set-face-attribute 'fixed-pitch-serif nil :family my-serif-font)
(set-face-attribute 'variable-pitch nil :family my-sans-font)

(defun my-fontsets (&optional frame)
  "Ensure Nerd icons, braille and emoji glyphs resolve cleanly on FRAME."
  (when (display-graphic-p frame)
    (set-fontset-font t '(#xe000 . #xffdd) (font-spec :family "Symbols Nerd Font Mono") frame 'prepend)
    (set-fontset-font t '(#xf0000 . #xfffff) (font-spec :family "Symbols Nerd Font Mono") frame 'prepend)
    (set-fontset-font t '(#xe000 . #xffdd) (font-spec :family my-icon-font) frame 'prepend)
    (set-fontset-font t '(#xf0000 . #xfffff) (font-spec :family my-icon-font) frame 'prepend)
    ;; Lilex has no Braille glyphs; DejaVu Sans renders clean empty U+2800 with no guide dots.
    (set-fontset-font t '(#x2800 . #x28ff) (font-spec :family "DejaVu Sans") frame 'prepend)
    (set-fontset-font t 'emoji (font-spec :family "Noto Color Emoji") frame 'prepend)))

(add-hook 'after-make-frame-functions #'my-fontsets)
(add-to-list 'face-font-rescale-alist '("DejaVu Sans" . 0.82))
(my-fontsets)

(use-package nerd-icons
  :demand t
  :custom
  (nerd-icons-font-family my-icon-font))

(defvar my-nerd-icons-colors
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

(defun my-nerd-icons-faces (&rest _)
  "Paint nerd-icons' colour faces with the matching Modus colours."
  (when (fboundp 'modus-themes-get-color-value)
    (pcase-dolist (`(,name . ,color) my-nerd-icons-colors)
      (when-let* ((face (intern-soft (format "nerd-icons-%s" name)))
                  ((facep face)))
        (set-face-attribute face nil :foreground (modus-themes-get-color-value color))))))

(add-hook 'enable-theme-functions #'my-nerd-icons-faces 90)

(defvar my-flat-faces
  '(tab-bar tab-bar-tab tab-bar-tab-inactive tab-line tab-line-tab
    tab-line-tab-active tab-line-tab-inactive tab-line-tab-current))

(defun my-flatten-frame (&rest _)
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
      (dolist (face my-flat-faces)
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

(add-hook 'enable-theme-functions #'my-flatten-frame 85)
(add-hook 'server-after-make-frame-hook #'my-flatten-frame)

(use-package spacious-padding
  :demand t
  :custom
  (spacious-padding-widths '(:internal-border-width 24 :header-line-width 0
                             :mode-line-width 0 :tab-width 0
                             :right-divider-width 1 :scroll-bar-width 0
                             :fringe-width 6))
  :config
  (spacious-padding-mode 1))

(defun my-meow-state ()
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

(defun my-tty-status (state status active)
  "Return a plain-text fallback badge for STATE and STATUS in TTY frames."
  (let* ((bg-main (or (my-hex-color (face-background 'default nil t) 'bg-main) "#0d0e1c"))
         (bg-dim (or (modus-themes-get-color-value 'bg-dim) "#1d2235"))
         (fg-main (or (my-hex-color (face-foreground 'default nil t) 'fg-main) "#ffffff"))
         (fg-dim (or (modus-themes-get-color-value 'fg-dim) "#989898"))
         (state-face (if active
                         `(:family ,my-font :background ,fg-main
                           :foreground ,bg-main :weight bold)
                       `(:family ,my-font :background ,bg-dim
                         :foreground ,fg-dim)))
         (status-face (cond ((equal status "**") '(:inherit my-popout :weight bold))
                            (t `(:inherit my-faded :family ,my-font)))))
    (if state
        (concat (propertize (format " %s " state) 'face state-face)
                " "
                (propertize status 'face status-face))
      (propertize (format " %s " status) 'face state-face))))

(defun my-modeline-badge (label)
  "Return a single squircle SVG pill showing LABEL, matching `my-modeline-status'."
  (let* ((focused (not (eq (frame-focus-state) nil)))
         (active (and focused (eq (get-buffer-window) nano-modeline--selected-window)))
         (color (if active
                    (or (my-hex-color (face-foreground 'default nil t) 'fg-main) "#ffffff")
                  (or (modus-themes-get-color-value 'fg-dim) "#989898"))))
    (if (display-graphic-p)
        (propertize label 'display (my-svg-tag label color active))
      (my-tty-status nil label active))))

(defun my-modeline-status ()
  "Return the Meow state and buffer status (`RW', `**', `RO') in one squircle SVG pill.
When this pane and frame are selected, the left half is solid white and the
right half stays transparent glass; when unselected, both halves stay hollow."
  (let* ((state (my-meow-state))
         (status (cond (buffer-read-only "RO") ((buffer-modified-p) "**") (t "RW")))
         (focused (not (eq (frame-focus-state) nil)))
         (active (and focused (eq (get-buffer-window) nano-modeline--selected-window)))
         (color (if active
                    (or (my-hex-color (face-foreground 'default nil t) 'fg-main) "#ffffff")
                  (or (modus-themes-get-color-value 'fg-dim) "#989898"))))
    (cond ((not (display-graphic-p))
           (my-tty-status state status active))
          (state
           (propertize (concat state status) 'display
                       (my-svg-joined state status color active)))
          (t
           (propertize status 'display (my-svg-tag status color active))))))

(defun my-refresh-header-on-focus ()
  "Redraw header-line status pills when frame focus changes."
  (force-mode-line-update t))

(add-function :after after-focus-change-function #'my-refresh-header-on-focus)

(defun my-modeline-icon ()
  "Return the buffer's file-type icon and a space."
  (concat (nerd-icons-icon-for-buffer) " "))

(defun my-modeline-crumbs ()
  "Return the breadcrumb to the definition at point, faded."
  (let ((crumbs (and (fboundp 'breadcrumb-imenu-crumbs) (breadcrumb-imenu-crumbs))))
    (if (and crumbs (not (string-empty-p crumbs)))
        (propertize (concat (substring-no-properties crumbs) "  ")
                    'face (nano-modeline-face 'secondary))
      "")))

(defun my-modeline-text (&optional default)
  "Install the status line for text buffers, or for every buffer with DEFAULT."
  (funcall nano-modeline-position
           '((my-modeline-status) " "
             (my-modeline-icon)
             (nano-modeline-buffer-name) " "
             (nano-modeline-git-info))
           '((nano-modeline-cursor-position)
             (nano-modeline-window-dedicated))
           default))

(defun my-modeline-prog ()
  "Install the status line for code buffers."
  (funcall nano-modeline-position
           '((my-modeline-status) " "
             (my-modeline-icon)
             (nano-modeline-buffer-name) " "
             (nano-modeline-git-info))
           '((my-modeline-crumbs)
             (nano-modeline-cursor-position)
             (nano-modeline-window-dedicated))))

(defun my-modeline-org ()
  "Install the status line for Org buffers."
  (funcall nano-modeline-position
           '((my-modeline-status) " "
             (my-modeline-icon)
             (nano-modeline-org-buffer-name) " "
             (nano-modeline-git-info))
           '((my-modeline-words)
             (nano-modeline-cursor-position)
             (nano-modeline-window-dedicated))))

(defun my-modeline-pdf-page ()
  "Return the current and total page count for `pdf-view-mode'."
  (if-let* ((cur (ignore-errors (pdf-view-current-page)))
            (total (ignore-errors (pdf-cache-number-of-pages))))
      (propertize (format "Page %d/%d  " cur total)
                  'face (nano-modeline-face 'secondary))
    ""))

(defun my-modeline-pdf ()
  "Install the status line for `pdf-view-mode' buffers."
  (funcall nano-modeline-position
           '((my-modeline-status) " "
             (my-modeline-icon)
             (nano-modeline-buffer-name))
           '((my-modeline-pdf-page)
             (nano-modeline-window-dedicated))))

(defun my-modeline-sheet-info ()
  "Return the active sheet name and workbook index for `my-sheet-mode'."
  (if (bound-and-true-p my-sheet-current)
      (let* ((names (bound-and-true-p my-sheet-names))
             (idx (and names (cl-position my-sheet-current names :test #'equal)))
             (label (if (and idx (> (length names) 1))
                        (format "%s [%d/%d]" my-sheet-current (1+ idx) (length names))
                      my-sheet-current)))
        (propertize label 'face (nano-modeline-face 'secondary)))
    ""))

(defun my-modeline-sheet ()
  "Install the status line for `my-sheet-mode' buffers."
  (funcall nano-modeline-position
           '((my-modeline-status) " "
             (my-modeline-icon)
             (nano-modeline-buffer-name) "  "
             (my-modeline-sheet-info))
           '((nano-modeline-cursor-position)
             (nano-modeline-window-dedicated))))

(defun my-modeline-org-agenda ()
  "Install the status line for `org-agenda-mode' with the squircle ORG pill."
  (add-hook 'post-command-hook #'force-mode-line-update nil t)
  (funcall nano-modeline-position
           '((my-modeline-badge "ORG") " "
             (nano-modeline-buffer-name "Agenda"))
           '((nano-modeline-org-agenda-date) " "
             (nano-modeline-window-dedicated))))

(defun my-modeline-org-capture ()
  "Install the status line for `org-capture-mode' with the squircle ORG pill."
  (funcall nano-modeline-position
           '((my-modeline-badge "ORG") " "
             (nano-modeline-buffer-name "Capture") " "
             (nano-modeline-org-capture-description))
           `((lambda () (propertize "C-c C-c save · C-c C-k cancel "
                                    'face (nano-modeline-face 'secondary)))
             (nano-modeline-window-dedicated))))

(defun my-nano-modeline-buffer-status (&optional status _padding)
  "Render `nano-modeline-buffer-status' using the transparent squircle SVG pill."
  (if status
      (my-modeline-badge status)
    (my-modeline-status)))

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
     (secondary-active . (my-faded))
     (secondary-inactive . (my-faded))))
  :hook ((prog-mode . my-modeline-prog)
         (text-mode . my-modeline-text)
         (org-mode . my-modeline-org)
         (pdf-view-mode . my-modeline-pdf)
         (my-sheet-mode . my-modeline-sheet)
         (org-agenda-mode . my-modeline-org-agenda)
         (org-capture-mode . my-modeline-org-capture))
  :config
  (advice-add 'nano-modeline-buffer-status :override #'my-nano-modeline-buffer-status)
  (my-modeline-text t))

(defface my-faded
  '((t :inherit shadow))
  "Face for secondary text: paths, annotations and hints.")

(defface my-salient
  '((t :inherit font-lock-function-name-face))
  "Face for text that should stand out with the theme's accent.")

(defface my-popout
  '((t :inherit error))
  "Face for text that must catch the eye.")

(defface my-strong
  '((t :weight semibold))
  "Face for structural text such as headings.")

(defface my-subtle
  '((t :inherit highlight))
  "Face for a background that sets an area apart.")

(defface my-pulse
  '((t :inherit my-subtle))
  "Face for the pulse that marks the line after a jump.")

(defvar my-label-cache (make-hash-table :test #'equal))

(defun my-mix-colors (color base amount)
  "Mix hex COLOR into hex BASE by AMOUNT, from 0 to 1."
  (let ((rgb (and (stringp color) (color-values-from-color-spec color)))
        (under (and (stringp base) (color-values-from-color-spec base))))
    (if (and rgb under)
        (apply #'format "#%02x%02x%02x"
               (cl-mapcar (lambda (a b) (round (/ (+ (* amount a) (* (- 1 amount) b)) 257.0)))
                          rgb under))
      color)))

(defun my-hex-color (color fallback)
  "Return COLOR when it is a #RRGGBB hex string, else modus palette FALLBACK."
  (if (and (stringp color) (string-match-p "\\`#[[:xdigit:]]\\{6\\}\\'" color))
      color
    (and (fboundp 'modus-themes-get-color-value)
         (modus-themes-get-color-value fallback))))

(defun my-shade (amount)
  "Return the theme's text color mixed into its background by AMOUNT."
  (my-mix-colors
   (my-hex-color (face-foreground 'default nil t) 'fg-main)
   (my-hex-color (face-background 'default nil t) 'bg-main)
   amount))

(defun my-faded-color ()
  "Return the theme's text color faded halfway into the background."
  (my-shade 0.5))

(defun my-svg-cached (key draw)
  "Return the image for KEY in the window's font, calling DRAW to make it."
  (let ((key (list key (window-font-width) (window-font-height) line-spacing)))
    (or (gethash key my-label-cache)
        (puthash key (funcall draw) my-label-cache))))

(use-package svg-lib
  :commands svg-lib-tag)

(defun my-svg-style (color filled)
  "Return `svg-lib' style elements for a tag in COLOR, FILLED or outlined."
  (let ((page (or (my-hex-color (face-background 'default nil t) 'bg-main) "#0d0e1c")))
    (list :foreground (if filled page color) :background (if filled color page)
          :stroke (if filled 0 1) :radius 4 :padding 1 :margin 0 :height 0.9
          :font-family my-font :font-weight 500
          :font-size (round (* (/ (face-attribute 'default :height nil t) 10.0)
                               (/ (float (window-font-height)) (frame-char-height)))))))

(defun my-svg-metrics ()
  "Return font metrics plist for status pills in the current window."
  (let* ((ch (+ (window-font-height) (or line-spacing 0)))
         (pt (* (/ (face-attribute 'default :height nil t) 10.0)
                (/ (float (window-font-height)) (frame-char-height))))
         (info (font-info (format "%s-%.1f" my-font pt)))
         (fsize (* (aref info 2) 0.80))
         (tcw (* (aref info 11) 0.88))
         (h (max 20 (round (* ch 1.0)))))
    (list :h h :fsize fsize :tcw tcw)))

(defun my-svg-tag (label color &optional filled font-family &rest args)
  "Return an svg tag showing LABEL in COLOR, FILLED or hollow (transparent).
Optional FONT-FAMILY overrides `my-font'.  ARGS are forwarded to `svg-lib-tag'."
  (let ((family (or font-family my-font)))
    (my-svg-cached
     (list 'tag label color filled family args)
     (lambda ()
       (if args
           (apply #'svg-lib-tag label nil (append args (my-svg-style color filled)))
         (require 'svg)
         (require 'dom)
         (let* ((m (my-svg-metrics))
                (h (plist-get m :h))
                (fsize (plist-get m :fsize))
                (tcw (plist-get m :tcw))
                (w (max 28 (round (+ (* (length label) tcw) 14))))
                (r 5.5)
                (page (or (my-hex-color (face-background 'default nil t) 'bg-main) "#0d0e1c"))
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

(defun my-svg-dom (image)
  "Return the svg document of IMAGE."
  (with-temp-buffer
    (insert (plist-get (cdr image) :data))
    (car (xml-parse-region (point-min) (point-max)))))

(defun my-svg-joined (left right color &optional left-filled)
  "Return one squircle pill in COLOR, transparent-hollow or filled on LEFT.
When LEFT-FILLED is non-nil, LEFT is filled and RIGHT is hollow; when nil,
both halves stay hollow with a center divider and transparent background."
  (my-svg-cached
   (list 'joined left right color (and left-filled t))
   (lambda ()
     (require 'svg)
     (let* ((m (my-svg-metrics))
            (h (plist-get m :h))
            (fsize (plist-get m :fsize))
            (tcw (plist-get m :tcw))
            (left-w (max 36 (round (+ (* (length left) tcw) 14))))
            (right-w (max 28 (round (+ (* (length right) tcw) 12))))
            (total-w (+ left-w right-w))
            (r 5.5)
            (page (or (my-hex-color (face-background 'default nil t) 'bg-main) "#0d0e1c"))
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
                 :font-family my-font
                 :font-weight (if left-filled 700 600)
                 :font-size (format "%.2f" fsize)
                 :letter-spacing "0.04em"
                 :text-anchor "middle"
                 :dominant-baseline "central"
                 :fill (if left-filled page color)
                 :x (/ left-w 2.0) :y (+ (/ h 2.0) 0.5))
       (svg-text svg right
                 :font-family my-font
                 :font-weight 600
                 :font-size (format "%.2f" fsize)
                 :letter-spacing "0.04em"
                 :text-anchor "middle"
                 :dominant-baseline "central"
                 :fill color
                 :x (+ left-w (/ right-w 2.0)) :y (+ (/ h 2.0) 0.5))
       (svg-image svg :ascent 'center :scale 0.5 :mask 'heuristic)))))

(defun my-svg-progress (text value color)
  "Return a progress bar filled to VALUE joined to a tag showing TEXT, in COLOR."
  (my-svg-cached
   (list 'progress text value color)
   (lambda ()
     (svg-image (svg-lib-concat
                 (apply #'svg-lib-progress-bar (max value 0.1) nil
                        (append '(:width 5 :padding 2)
                                (my-svg-style color nil)))
                 (apply #'svg-lib-tag text nil (my-svg-style color t)))
                :ascent 'center))))

(defun my-set-face (face &rest attributes)
  "Set ATTRIBUTES on FACE when it exists."
  (when (facep face)
    (apply #'set-face-attribute face nil attributes)))

(defun my-reset-face (face role)
  "Clear FACE's own look and make it inherit ROLE, as NANO's `set-face' does."
  (my-set-face face :foreground 'unspecified :background 'unspecified
                    :family 'unspecified :slant 'unspecified :weight 'unspecified
                    :height 'unspecified :underline 'unspecified :overline 'unspecified
                    :box 'unspecified :inherit role))

(defun my-quiet-faces (&rest _)
  "Fade secondary text and keep highlights subtle."
  (let ((text (my-hex-color (face-foreground 'default nil t) 'fg-main))
        (faded (my-faded-color))
        (subtle (my-shade 0.07))
        (strong (my-shade 0.16))
        (salient (my-hex-color (face-foreground 'link nil t) 'fg-link))
        (popout (my-hex-color (face-foreground 'error nil t) 'err))
        (background (my-hex-color (face-background 'default nil t) 'bg-main))
        (selection (and (fboundp 'modus-themes-get-color-value)
                        (modus-themes-get-color-value 'bg-completion)))
        (border (and (fboundp 'modus-themes-get-color-value)
                     (modus-themes-get-color-value 'border))))
    (when (and (stringp text) (stringp faded) (stringp subtle) (stringp salient))
      (clrhash my-label-cache)
      (set-face-attribute 'my-faded nil :inherit nil :foreground faded)
      (my-set-face 'vertico-current :inherit nil :background selection :extend t)
      (my-set-face 'vertico-group-title :inherit 'my-faded :slant 'normal)
      (my-set-face 'vertico-group-separator :inherit 'my-faded :strike-through t)
      (dolist (face '(orderless-match-face-0 orderless-match-face-1 orderless-match-face-2
                      orderless-match-face-3 completions-common-part))
        (my-set-face face :inherit nil :background 'unspecified
                           :foreground salient :weight 'bold))
      (dolist (face (face-list))
        (when (and (string-prefix-p "marginalia-" (symbol-name face))
                   (not (eq face 'marginalia-key)))
          (set-face-attribute face nil :inherit 'my-faded
                              :family my-font :foreground 'unspecified
                              :background 'unspecified :weight 'normal :slant 'normal)))
      (my-set-face 'marginalia-key :family my-font :inherit nil :foreground text :weight 'semibold)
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
        (my-set-face 'fill-column-indicator :foreground bg-inactive :background 'unspecified)
        (my-set-face 'corfu-default :family my-font :slant 'normal
                       :background bg-dim :foreground text)
        (my-set-face 'corfu-popupinfo :inherit 'corfu-default :family my-font
                       :weight 'regular :slant 'normal :background bg-dim
                       :foreground text :height 1.0)
        (my-set-face 'corfu-bar :background fg-dim)
        (my-set-face 'corfu-annotations :inherit nil :family my-font
                       :foreground annot :slant 'normal)
        (my-set-face 'eldoc-box-body :family my-font :weight 'regular :slant 'normal)
        (my-set-face 'child-frame-border :background border)
        (my-set-face 'my-tty-border :foreground border)
        (my-set-face 'which-key-key-face :family my-font :inherit nil :foreground salient :weight 'bold)
        (my-set-face 'which-key-separator-face :inherit 'my-faded)
        (my-set-face 'which-key-group-description-face :family my-font :inherit 'my-strong)
        (my-set-face 'which-key-command-description-face :family my-font :inherit nil :foreground text)
        (my-set-face 'which-key-note-face :inherit 'my-faded)
        (my-set-face 'which-key-special-key-face :inherit 'my-faded)
        (setq pdf-view-midnight-colors (cons text bg-main))
        (my-set-face 'csv-separator-face :foreground fg-dim)
        (my-set-face 'cursor :background text)
        (dolist (cursor-face '(meow-normal-cursor
                               meow-unknown-cursor
                               meow-insert-cursor
                               meow-beacon-cursor
                               meow-motion-cursor
                               meow-keypad-cursor))
          (my-set-face cursor-face :background text))
        (my-set-face 'secondary-selection :inherit nil :background bg-dim
                          :foreground 'unspecified :extend nil)
        (my-set-face 'meow-beacon-fake-cursor :inherit nil :background magenta-cooler
                          :foreground bg-main :weight 'bold :extend nil)
        (my-set-face 'meow-beacon-fake-selection :inherit nil :background bg-lavender
                          :foreground text :box (list :line-width '(-1 . -1) :color magenta-cooler))
        (dolist (face '(meow-position-highlight-number
                        meow-position-highlight-number-1
                        meow-position-highlight-reverse-number-1))
          (my-set-face face :inherit nil :family my-font
                            :background 'unspecified :box nil :height 'unspecified
                            :foreground fg-dim :weight 'regular))
        (dolist (face '(meow-position-highlight-number-2
                        meow-position-highlight-reverse-number-2
                        meow-position-highlight-number-3
                        meow-position-highlight-reverse-number-3))
          (my-set-face face :inherit nil :family my-font
                            :background 'unspecified :box nil :height 'unspecified
                            :foreground faded :weight 'regular))
        (my-set-face 'meow-region-cursor-1 :inherit nil :background bg-blue-intense
                          :foreground text)
        (my-set-face 'meow-region-cursor-2 :inherit nil :background selection
                          :foreground text)
        (my-set-face 'meow-region-cursor-3 :inherit nil :background bg-blue-subtle
                          :foreground text)
        (my-set-face 'meow-search-highlight :inherit nil :background bg-hover
                          :foreground 'unspecified :weight 'unspecified)
        (my-set-face 'meow-search-indicator :inherit nil :family my-font
                          :foreground fg-dim :weight 'regular)
        (my-set-face 'meow-cheatsheet-highlight :inherit 'meow-cheatsheet-command
                          :foreground blue-cooler :weight 'bold)
        (my-set-face 'meow-keypad-cannot-display :inherit 'my-faded
                          :foreground 'unspecified)
        (my-set-face 'avy-background-face :inherit nil :foreground faded :background 'unspecified)
        (my-set-face 'avy-lead-face :inherit nil :family my-font
                          :background 'unspecified :box nil :foreground salient :weight 'bold)
        (my-set-face 'avy-lead-face-0 :inherit nil :family my-font
                          :background 'unspecified :box nil :foreground magenta-cooler :weight 'bold)
        (my-set-face 'avy-lead-face-1 :inherit nil :family my-font
                          :background 'unspecified :box nil :foreground fg-dim :weight 'regular)
        (my-set-face 'avy-lead-face-2 :inherit nil :family my-font
                          :background 'unspecified :box nil :foreground salient :weight 'bold)
        (my-set-face 'avy-goto-char-timer-face :inherit nil :background bg-hover
                          :foreground 'unspecified :weight 'unspecified)
        (my-set-face 'aw-background-face :inherit nil :foreground faded :background 'unspecified)
        (my-set-face 'aw-leading-char-face :inherit nil :family my-font
                          :background 'unspecified :box nil :foreground salient
                          :weight 'bold :height 1.8)
        (my-set-face 'iedit-occurrence :inherit nil :background bg-lavender
                          :foreground text :box (list :line-width '(-1 . -1) :color magenta-cooler))
        (my-set-face 'iedit-read-only-occurrence :inherit nil :background bg-dim
                          :foreground fg-dim :box (list :line-width '(-1 . -1) :color border))
        (my-set-face 'wgrep-face :inherit nil :background bg-blue-subtle :foreground text)
        (my-set-face 'wgrep-file-face :inherit nil :background bg-dim :foreground blue-cooler)
        (my-set-face 'wgrep-done-face :inherit nil
                          :foreground (or (face-foreground 'success nil t) cyan-cooler)
                          :background 'unspecified)
        (my-set-face 'wgrep-delete-face :inherit nil
                          :foreground (or (face-foreground 'error nil t) magenta-warmer)
                          :strike-through t :background 'unspecified)
        (my-set-face 'wgrep-reject-face :inherit nil
                          :foreground (or (face-foreground 'error nil t) magenta-warmer)
                          :weight 'bold :background 'unspecified)
        (my-set-face 'dirvish-hl-line :inherit nil :background selection :extend t)
        (my-set-face 'dirvish-hl-line-inactive :inherit nil :background bg-dim :extend t)
        (dolist (face '(dirvish-file-size dirvish-file-time))
          (my-set-face face :inherit 'my-faded :foreground 'unspecified
                         :family my-font))
        (dolist (face '(dirvish-subtree-state
                        dirvish-subtree-guide dirvish-collapse-dir-face
                        dirvish-collapse-empty-dir-face dirvish-inactive))
          (my-set-face face :inherit 'my-faded :foreground 'unspecified))
        (my-set-face 'dirvish-free-space :inherit 'my-salient :foreground 'unspecified)
        (my-set-face 'dirvish-media-info-heading :inherit 'my-strong :foreground 'unspecified)
        (my-set-face 'dirvish-vc-edited-state :inherit nil :background 'unspecified
                       :foreground (or (face-foreground 'warning nil t) yellow-warmer))
        (my-set-face 'dirvish-vc-added-state :inherit nil :background 'unspecified
                       :foreground (or (face-foreground 'success nil t) fg-dim))
        (dolist (face '(dirvish-vc-removed-state dirvish-vc-missing-state
                        dirvish-vc-conflict-state dirvish-vc-needs-merge-face))
          (my-set-face face :inherit nil :background 'unspecified
                         :foreground (or (face-foreground 'error nil t) popout)))
        (dolist (face '(dirvish-vc-locked-state dirvish-vc-needs-update-state))
          (my-set-face face :inherit nil :background 'unspecified :foreground blue-cooler))
        (my-set-face 'dirvish-vc-unregistered-face :inherit nil :background 'unspecified
                       :foreground fg-dim)
        (my-set-face 'dirvish-media-info-property-key
                          :inherit 'my-faded :foreground 'unspecified
                          :family my-font :weight 'medium :slant 'normal)
        (face-spec-set 'flymake-error-fringe `((t :foreground ,popout :background unspecified))
                       'face-override-spec)
        (face-spec-set 'flymake-warning-fringe `((t :foreground ,yellow-warmer :background unspecified))
                       'face-override-spec)
        (face-spec-set 'flymake-note-fringe `((t :foreground ,cyan-cooler :background unspecified))
                       'face-override-spec)
        (face-spec-set 'eglot-code-action-indicator-face
                       `((t :foreground ,yellow-warmer :background unspecified :weight regular))
                       'face-override-spec))
      (my-set-face 'corfu-current :inherit nil :family my-font :slant 'normal
                         :background selection :foreground text :weight 'bold)
      (my-set-face 'corfu-border :background border)
      (my-set-face 'completion-preview :inherit 'my-faded :foreground 'unspecified)
      (my-set-face 'completion-preview-common :inherit 'my-faded
                         :foreground 'unspecified :underline nil)
      (my-set-face 'completion-preview-exact :inherit 'my-faded
                         :foreground 'unspecified :underline t)
      (my-set-face 'corfu-deprecated :inherit 'my-faded :foreground 'unspecified
                         :strike-through t)
      (set-face-attribute 'my-salient nil :inherit nil :foreground salient)
      (set-face-attribute 'my-popout nil :inherit nil :foreground popout)
      (set-face-attribute 'my-strong nil :inherit nil :family my-bold-font
                          :foreground text :weight 'semibold)
      (set-face-attribute 'my-subtle nil :inherit nil :background subtle)
      (my-reset-face 'bold 'my-strong)
      (my-set-face 'bold :family my-bold-font :weight 'bold)
      (my-reset-face 'bold-italic 'my-strong)
      (my-set-face 'bold-italic :family my-bold-italic-font :weight 'bold :slant 'italic)
      (my-reset-face 'italic 'my-faded)
      (my-set-face 'italic :family my-italic-font :weight 'regular :slant 'italic)
      (dolist (face '(font-lock-comment-face font-lock-comment-delimiter-face))
        (my-set-face face :family my-italic-font :weight 'regular :slant 'italic))
      (dolist (face '(font-lock-doc-face font-lock-doc-markup-face))
        (my-set-face face :family my-italic-font :weight 'regular :slant 'italic))
      (dolist (face '(org-document-title
                      org-level-1 org-level-2 org-level-3 org-level-4
                      org-level-5 org-level-6 org-level-7 org-level-8))
        (my-set-face face :family my-sans-font))
      (dolist (face '(outline-1 outline-2 outline-3 outline-4
                      outline-5 outline-6 outline-7 outline-8
                      markdown-header-face-1 markdown-header-face-2
                      markdown-header-face-3 markdown-header-face-4
                      markdown-header-face-5 markdown-header-face-6))
        (my-set-face face :family my-font))
      (dolist (face (face-list))
        (when (eq (face-attribute face :family nil) 'unspecified)
          (let* ((slant (face-attribute face :slant nil))
                 (weight (face-attribute face :weight nil))
                 (italic-p (memq slant '(italic oblique)))
                 (bold-p (memq weight '(bold semibold extrabold))))
            (cond
             ((and italic-p bold-p)
              (set-face-attribute face nil :family my-bold-italic-font))
             (italic-p
              (set-face-attribute face nil :family my-italic-font))
             (bold-p
              (set-face-attribute face nil :family my-bold-font))))))
      (dolist (face '(mode-line mode-line-active mode-line-inactive))
        (face-spec-set face `((t :inherit nil :height 0.1
                                 :background ,(or background 'unspecified)
                                 :foreground ,(or background 'unspecified)
                                 :box nil :overline nil :underline nil))
                       'face-override-spec))
      (set-face-attribute 'my-pulse nil :background strong :extend t)
      (my-set-face 'line-number :family my-font)
      (face-spec-set 'line-number-current-line
                     `((t :inherit line-number :family ,my-font
                          :foreground ,text :background unspecified
                          :weight bold))
                     'face-override-spec)
      (my-set-face 'nano-modeline-active :inherit nil :family my-font
                         :foreground text :background 'unspecified :box nil)
      (my-set-face 'nano-modeline-inactive :inherit nil :family my-font
                         :foreground faded :background 'unspecified :box nil)
      (my-set-face 'nano-modeline-status :inherit 'bold :family my-font
                         :foreground (or background 'unspecified) :background faded)
      (my-set-face 'minibuffer-prompt :inherit 'my-faded :foreground 'unspecified
                         :weight 'normal))))

(add-hook 'after-init-hook
          (lambda ()
            (dolist (feature '(org markdown-mode nov dirvish dirvish-widgets
                               corfu corfu-popupinfo marginalia which-key eldoc-box
                               csv-mode avy ace-window iedit iedit-lib wgrep
                               flymake eglot))
              (with-eval-after-load feature
                (my-quiet-faces)))))

(add-hook 'enable-theme-functions #'my-quiet-faces 90)
(defun my-theme-faces ()
  "Derive faces again in a frame that can resolve the theme's colors.
That is a graphical frame when there is one.  A terminal frame shows the
terminal's own background, so it gets the theme's for the derivation."
  (if-let* ((frame (seq-find #'display-graphic-p (frame-list))))
      (with-selected-frame frame
        (run-hook-with-args 'enable-theme-functions (car custom-enabled-themes)))
    (set-face-background 'default (modus-themes-get-color-value 'bg-main) (selected-frame))
    (run-hook-with-args 'enable-theme-functions (car custom-enabled-themes))
    (my-transparent-background)))

(add-hook 'server-after-make-frame-hook #'my-theme-faces)
(add-hook 'after-init-hook #'my-quiet-faces 90)
(add-hook 'tty-setup-hook #'my-theme-faces)
(add-hook 'after-make-frame-functions
          (lambda (frame)
            (unless (display-graphic-p frame)
              (with-selected-frame frame
                (my-theme-faces)))))

(setq modus-themes-headings '((0 . (semibold 1.4)) (1 . (semibold 1.3)) (2 . (semibold 1.15)) (t . (semibold 1.0))))
(load-theme 'modus-vivendi-tinted t)


(defun my-transparent-background (&rest _)
  "Let a terminal's own translucency show through in text frames."
  (dolist (frame (frame-list))
    (unless (or (display-graphic-p frame)
                (equal (terminal-name (frame-terminal frame)) "initial_terminal"))
      (set-face-background 'default "unspecified-bg" frame))))

(add-hook 'enable-theme-functions #'my-transparent-background 90)
(add-hook 'after-make-frame-functions #'my-transparent-background 90)

(xterm-mouse-mode 1)
(setq xterm-extra-capabilities '(modifyOtherKeys getSelection setSelection)
      mouse-wheel-scroll-amount '(3 ((shift) . 1))
      mouse-wheel-progressive-speed nil)

(require 'disp-table)
(unless standard-display-table
  (setq standard-display-table (make-display-table)))
(standard-display-unicode-special-glyphs)

(defface my-tty-border
  `((t :foreground ,(modus-themes-get-color-value 'border)))
  "Face of window dividers and child frame borders in a terminal.")

(dolist (slot '(vertical-border box-vertical box-horizontal box-down-right
                box-down-left box-up-right box-up-left))
  (set-display-table-slot standard-display-table slot
                          (make-glyph-code (glyph-char (display-table-slot standard-display-table slot))
                                           'my-tty-border)))
(set-display-table-slot standard-display-table 'truncation (make-glyph-code ?…))
(set-display-table-slot standard-display-table 'wrap (make-glyph-code ?↩))

(use-package kkp
  :demand t
  :config
  (global-kkp-mode 1))

(setq x-gtk-resize-child-frames 'resize-mode)

(defun my-delete-focused-child-frame (hide &optional frame &rest args)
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
(advice-add 'make-frame-invisible :around #'my-delete-focused-child-frame)

(defface my-label
  '((t :height 0.8 :width condensed :weight semibold :slant normal
       :inverse-video t))
  "Base face for keyword labels, drawn like Org's todo labels.")

(defface my-label-todo
  '((t :inherit (font-lock-function-name-face my-label)))
  "Label for work still to do.")

(defface my-label-next
  '((t :inherit (font-lock-string-face my-label)))
  "Label for work in progress.")

(defface my-label-wait
  '((t :inherit (font-lock-keyword-face my-label)))
  "Label for work on hold.")

(defface my-label-fix
  '((t :inherit (error my-label)))
  "Label for something broken.")

(defface my-label-hack
  '((t :inherit (warning my-label)))
  "Label for a workaround.")

(defface my-label-note
  '((t :inherit (shadow my-label)))
  "Label for a remark or finished work.")

(use-package hl-todo
  :hook (prog-mode . hl-todo-mode)
  :custom
  (hl-todo-keyword-faces
   '(("TODO" . my-label-todo)
     ("NEXT" . my-label-next)
     ("PROG" . my-label-next)
     ("WIP" . my-label-next)
     ("HOLD" . my-label-wait)
     ("WAIT" . my-label-wait)
     ("MAYBE" . my-label-wait)
     ("TEMP" . my-label-wait)
     ("FIXME" . my-label-fix)
     ("BUG" . my-label-fix)
     ("FAIL" . my-label-fix)
     ("DEBUG" . my-label-fix)
     ("DONT" . my-label-fix)
     ("XXXX*" . my-label-fix)
     ("HACK" . my-label-hack)
     ("KLUDGE" . my-label-hack)
     ("NOTE" . my-label-note)
     ("OKAY" . my-label-note)
     ("DONE" . my-label-note))))

(defun my-keyword-tag (keyword)
  "Return the tag for KEYWORD, colored by its `hl-todo' face."
  (let* ((entry (seq-find (lambda (entry)
                            (string-match-p (concat "\\`" (car entry) "\\'") keyword))
                          hl-todo-keyword-faces))
         (face (or (cdr entry) 'my-label-note)))
    (my-svg-tag keyword (face-foreground face nil t)
                  (memq face '(my-label-todo my-label-next my-label-fix)))))

(defun my-comment-keyword-tag (keyword)
  "Return the tag for comment KEYWORD, or nil outside a comment."
  (when (and (display-graphic-p)
             (save-match-data (save-excursion (nth 4 (syntax-ppss (match-beginning 1))))))
    (my-keyword-tag keyword)))

(defun my-svg-tags (tags)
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
            (my-svg-tags
             `((,(concat "\\_<\\(" (mapconcat #'car hl-todo-keyword-faces "\\|") "\\)\\_>")
                my-comment-keyword-tag)))))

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

(defvar my-popup-buffers
  '("\\`\\*compilation" "\\`\\*Help\\*" "\\`\\*helpful" "\\`\\*grep\\*" "\\`\\*xref\\*"
    "\\`\\*Occur\\*" "\\`\\*Flymake diagnostics" "\\`\\*eldoc" "\\`\\*Messages\\*"
    "\\`\\*Warnings\\*" "\\`\\*Backtrace\\*" "\\`\\*Compile-Log\\*" "\\`\\*Apropos\\*"
    "\\`\\*Async Shell Command\\*" "\\`\\*Shell Command Output\\*"
    "\\`\\*Embark \\(?:Export\\|Collect\\)" "\\`\\*vc-diff\\*" "\\`\\*Man ")
  "Buffers shown in the bottom popup instead of a normal window.")

(defun my-popup-buffer-p (buffer &optional _action)
  "Return non-nil when BUFFER belongs in the bottom popup."
  (let ((name (if (bufferp buffer) (buffer-name buffer) buffer)))
    (seq-some (lambda (regexp) (string-match-p regexp name)) my-popup-buffers)))

(add-to-list 'display-buffer-alist
             '(my-popup-buffer-p
               (display-buffer-reuse-window display-buffer-in-side-window)
               (side . bottom) (slot . 0) (window-height . 0.3)))

(setq display-buffer-base-action '((display-buffer-reuse-window display-buffer-same-window))
      switch-to-buffer-obey-display-actions t
      help-window-select t)

(defun my-close-popups ()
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
  (pulsar-face 'my-pulse)
  :config
  (dolist (command '(ace-window avy-goto-char-timer avy-goto-line avy-resume
                     windmove-left windmove-right windmove-up windmove-down
                     other-window my-window-previous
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

(defun my-free-scroll ()
  "Let point reach every line of this buffer's window."
  (setq-local scroll-margin 0))

(dolist (hook '(ghostel-mode-hook minibuffer-setup-hook
                pdf-view-mode-hook nov-mode-hook sqlite-mode-hook))
  (add-hook hook #'my-free-scroll))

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
