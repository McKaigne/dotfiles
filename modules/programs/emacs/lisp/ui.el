;;; ui.el -*- lexical-binding: t -*-

(add-to-list 'custom-theme-load-path (expand-file-name "themes" nixmacs-config-directory))
(add-to-list 'default-frame-alist `(alpha-background . ,nixmacs-glass))
(set-fringe-mode '(6 . 0))

(use-package nerd-icons
  :demand t)

(defvar nixmacs-flat-faces
  '(header-line header-line-inactive tab-bar tab-bar-tab tab-bar-tab-inactive tab-line tab-line-tab
    tab-line-tab-active tab-line-tab-inactive tab-line-tab-current))

(defun nixmacs-flatten-frame (&rest _)
  "Give bars, fringes and dividers the theme's background, with no borders."
  (when-let* ((background (face-background 'default (seq-find #'display-graphic-p
                                                               (frame-list))
                                           t))
              ((string-match-p "\\`#[[:xdigit:]]\\{6\\}\\'" background)))
    (dolist (face nixmacs-flat-faces)
      (when (facep face)
        (set-face-attribute face nil :background background :box nil
                            :overline nil :underline nil)))
    (dolist (face '(mode-line-highlight header-line-highlight))
      (when (facep face)
        (set-face-attribute face nil :box nil)))
    (dolist (face '(fringe internal-border))
      (set-face-attribute face nil :background background))
    (dolist (face '(vertical-border window-divider window-divider-first-pixel
                    window-divider-last-pixel))
      (set-face-attribute face nil :foreground background :background background))))

(add-hook 'enable-theme-functions #'nixmacs-flatten-frame 85)
(add-hook 'server-after-make-frame-hook #'nixmacs-flatten-frame)

(use-package spacious-padding
  :demand t
  :custom
  (spacious-padding-widths '(:internal-border-width 24 :header-line-width 0
                             :mode-line-width 0 :tab-width 0
                             :right-divider-width 24 :scroll-bar-width 0
                             :fringe-width 6))
  :config
  (spacious-padding-mode 1))

(defun nixmacs-meow-state ()
  "Return the Meow state as a status label, or nil outside Meow."
  (when (bound-and-true-p meow--current-state)
    (upcase (symbol-name meow--current-state))))

(defun nixmacs-modeline-status ()
  "Return the Meow state joined to the buffer status as rounded svg badges."
  (let* ((state (nixmacs-meow-state))
         (status (cond (buffer-read-only "RO") ((buffer-modified-p) "**") (t "RW")))
         (active (eq (get-buffer-window) nano-modeline--selected-window))
         (color (cond ((not active) (nixmacs-faded-color))
                      ((and (buffer-modified-p) (not buffer-read-only))
                       (face-foreground 'font-lock-function-name-face nil t))
                      (t (face-foreground 'default nil t))))
         (filled (and active (not buffer-read-only))))
    (cond ((not (and (display-graphic-p) (stringp color)))
           (nano-modeline-buffer-status (or state status)))
          (state
           (concat (propertize state 'display
                               (nixmacs-svg-label state color filled 'right))
                   (propertize status 'display
                               (nixmacs-svg-label status color nil 'left))))
          (t (propertize status 'display (nixmacs-svg-label status color filled))))))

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
             (nano-modeline-buffer-name) " "
             (nano-modeline-git-info))
           '((nano-modeline-cursor-position)
             (nano-modeline-window-dedicated))
           default))

(defun nixmacs-modeline-prog ()
  "Install the status line for code buffers."
  (funcall nano-modeline-position
           '((nixmacs-modeline-status) " "
             (nano-modeline-buffer-name) " "
             (nano-modeline-git-info))
           '((nixmacs-modeline-crumbs)
             (nano-modeline-cursor-position)
             (nano-modeline-window-dedicated))))

(defun nixmacs-modeline-org ()
  "Install the status line for Org buffers."
  (funcall nano-modeline-position
           '((nixmacs-modeline-status) " "
             (nano-modeline-org-buffer-name) " "
             (nano-modeline-git-info))
           '((nano-modeline-cursor-position)
             (nano-modeline-window-dedicated))))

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

(defun nixmacs-shade (amount)
  "Return the theme's text color mixed into its background by AMOUNT."
  (nixmacs-mix-colors (face-foreground 'default nil t)
                      (face-background 'default nil t) amount))

(defun nixmacs-faded-color ()
  "Return the theme's text color faded halfway into the background."
  (nixmacs-shade 0.5))

(defun nixmacs-svg-label (text color &optional filled crop)
  "Return a rounded label showing TEXT in COLOR, FILLED or outlined.
CROP is left or right to join the label to a neighbor on that side: that
side gets square corners, and a left crop leaves the seam to the neighbor."
  (require 'svg)
  (let* ((char-width (window-font-width))
         (line-height (+ (window-font-height)
                         (if (integerp line-spacing) line-spacing 0)))
         (key (list text color filled crop char-width line-height)))
    (or (gethash key nixmacs-label-cache)
        (puthash key (nixmacs-svg-label-draw text color filled crop
                                             char-width line-height)
                 nixmacs-label-cache))))

(defun nixmacs-svg-label-draw (text color filled crop char-width line-height)
  "Draw the label for `nixmacs-svg-label' with CHAR-WIDTH and LINE-HEIGHT."
  (let* ((page (face-background 'default nil t))
         (width (* (1+ (length text)) char-width))
         (height (round (* 0.9 line-height)))
         (stroke (if filled 0 1))
         (radius 4)
         (scale (/ (float (window-font-height)) (frame-char-height)))
         (font-size (* scale (aref (font-info (face-font 'default)) 2)))
         (svg (svg-create width height)))
    (cl-flet ((shape (x y w h fill r)
                (svg-rectangle svg x y w h :fill fill :rx r)
                (when (eq crop 'left)
                  (svg-rectangle svg x y (/ w 2.0) h :fill fill))
                (when (eq crop 'right)
                  (svg-rectangle svg (+ x (/ w 2.0)) y (/ w 2.0) h :fill fill))))
      (shape 0 0 width height color radius)
      (unless filled
        (let ((inset (if (eq crop 'left) 0 stroke)))
          (shape inset stroke (- width inset stroke) (- height (* 2 stroke))
                 page (- radius stroke)))))
    (svg-text svg text :font-family nixmacs-font :font-weight 500
              :font-size font-size :fill (if filled page color)
              :x (/ width 2.0) :y (/ height 2.0)
              :text-anchor "middle" :dominant-baseline "central")
    (svg-image svg :ascent 'center)))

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
  (let ((text (face-foreground 'default nil t))
        (faded (nixmacs-faded-color))
        (subtle (nixmacs-shade 0.07))
        (strong (nixmacs-shade 0.16))
        (salient (face-foreground 'font-lock-function-name-face nil t)))
    (when (and (stringp text) (stringp faded) (stringp subtle) (stringp salient))
      (clrhash nixmacs-label-cache)
      (set-face-attribute 'nixmacs-faded nil :inherit nil :foreground faded)
      (nixmacs-set-face 'vertico-current :inherit nil :background subtle :extend t)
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
      (nixmacs-set-face 'corfu-default :background subtle :foreground text)
      (nixmacs-set-face 'corfu-current :inherit nil :background strong :foreground text
                         :weight 'semibold)
      (nixmacs-set-face 'corfu-border :background faded)
      (nixmacs-set-face 'corfu-bar :background faded)
      (nixmacs-set-face 'corfu-annotations :inherit 'nixmacs-faded :foreground 'unspecified)
      (nixmacs-set-face 'corfu-deprecated :inherit 'nixmacs-faded :foreground 'unspecified
                         :strike-through t)
      (set-face-attribute 'nixmacs-salient nil :inherit nil :foreground salient)
      (set-face-attribute 'nixmacs-popout nil :inherit nil
                          :foreground (face-foreground 'error nil t))
      (set-face-attribute 'nixmacs-strong nil :inherit nil :foreground text
                          :weight 'semibold)
      (set-face-attribute 'nixmacs-subtle nil :inherit nil :background subtle)
      (nixmacs-reset-face 'bold 'nixmacs-strong)
      (nixmacs-set-face 'bold :weight 'medium)
      (nixmacs-reset-face 'bold-italic 'nixmacs-strong)
      (nixmacs-set-face 'bold-italic :weight 'medium)
      (nixmacs-reset-face 'italic 'nixmacs-faded)
      (nixmacs-set-face 'italic :weight 'light)
      (dolist (face '(mode-line mode-line-active mode-line-inactive))
        (nixmacs-set-face face :inherit nil :height 0.1 :background subtle
                           :foreground subtle :box nil :overline nil :underline nil))
      (nixmacs-set-face 'nano-modeline-active :inherit nil :foreground text
                         :background subtle :box nil)
      (nixmacs-set-face 'nano-modeline-inactive :inherit nil :foreground faded
                         :background subtle :box nil)
      (nixmacs-set-face 'nano-modeline-status :inherit 'bold :foreground
                         (face-background 'default nil t) :background faded)
      (nixmacs-set-face 'minibuffer-prompt :inherit 'nixmacs-faded :foreground 'unspecified
                         :weight 'normal)
      (nixmacs-set-face 'vertico-posframe-border :background faded)
      (dolist (face '(dashboard-banner-logo-title dashboard-footer-face
                      dashboard-footer-icon-face dashboard-navigator))
        (nixmacs-set-face face :inherit 'nixmacs-faded :foreground 'unspecified
                           :slant 'normal))
      (nixmacs-set-face 'dashboard-heading :inherit 'nixmacs-strong :foreground 'unspecified)
      (nixmacs-set-face 'dashboard-items-face :inherit nil :foreground text
                         :weight 'normal))))

(add-hook 'enable-theme-functions #'nixmacs-quiet-faces 90)
(add-hook 'server-after-make-frame-hook #'nixmacs-quiet-faces 90)
(add-hook 'after-init-hook #'nixmacs-quiet-faces 90)

(load-theme 'noctalia t)

(defun nixmacs-transparent-background (&rest _)
  "Let a terminal's own translucency show through in text frames."
  (dolist (frame (frame-list))
    (unless (display-graphic-p frame)
      (set-face-background 'default "unspecified-bg" frame))))

(add-hook 'enable-theme-functions #'nixmacs-transparent-background 90)
(add-hook 'after-make-frame-functions #'nixmacs-transparent-background 90)

(with-eval-after-load 'posframe
  (define-advice posframe--create-posframe (:after (&rest _) solid)
    (set-frame-parameter posframe--frame 'alpha-background 100)))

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
  :demand t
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
     ("DONE" . nixmacs-label-note)))
  :config
  (global-hl-todo-mode 1))

(defun nixmacs-todo-label (keyword)
  "Return the rounded label for comment KEYWORD, or nil when it has no face."
  (when-let* ((entry (seq-find (lambda (entry)
                                 (string-match-p (concat "\\`" (car entry) "\\'") keyword))
                               hl-todo-keyword-faces))
              (face (cdr entry))
              (color (face-foreground face nil t)))
    (nixmacs-svg-label keyword color
                       (memq face '(nixmacs-label-todo nixmacs-label-next nixmacs-label-fix)))))

(defun nixmacs-todo-labels (limit)
  "Draw comment keywords up to LIMIT as rounded labels."
  (when (display-graphic-p)
    (let ((case-fold-search nil)
          (regexp (concat "\\_<\\(" (mapconcat #'car hl-todo-keyword-faces "\\|") "\\)\\_>")))
      (while (re-search-forward regexp limit t)
        (let ((start (match-beginning 1))
              (end (match-end 1))
              (keyword (match-string 1)))
          (when-let* (((save-excursion (nth 4 (syntax-ppss start))))
                      (label (save-match-data (save-excursion (nixmacs-todo-label keyword)))))
            (put-text-property start end 'display label))
          (goto-char end)))))
  nil)

(defun nixmacs-todo-labels-setup ()
  "Show comment keywords in this buffer as rounded labels."
  (add-to-list (make-local-variable 'font-lock-extra-managed-props) 'display)
  (font-lock-add-keywords nil '((nixmacs-todo-labels)) t))

(add-hook 'prog-mode-hook #'nixmacs-todo-labels-setup)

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
  (indent-bars-display-on-blank-lines nil)
  (indent-bars-width-frac 0.15)
  (indent-bars-color '(shadow :face-bg nil :blend 0.4))
  (indent-bars-highlight-current-depth '(:face font-lock-function-name-face :blend 0.45)))

(use-package breadcrumb
  :commands breadcrumb-imenu-crumbs)

(use-package pulsar
  :demand t
  :custom
  (pulsar-pulse t)
  (pulsar-delay 0.04)
  (pulsar-iterations 8)
  (pulsar-face 'pulsar-magenta)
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
