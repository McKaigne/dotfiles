;;; deus-line.el -*- lexical-binding: t -*-

;;; Deus Line — Lambda × Mood Balanced

;; Native minimal mode-line for DeusEmachina:
;; - Surface (`ui.el`): calm lifted `bg-dim' strip on the active window with
;;   generous vertical breathing room via invisible `raise' cushions and zero
;;   borders; unfocused splits recede onto `bg-main'.
;; - Left: Polygon Progression Meow state (`○' normal, `△' insert, `□' motion,
;;   `⬠' keypad, `⬡' beacon), transient `REC'/`×N' live badges, `project/file'
;;   with inline ASCII status (`*' modified, `RO' read-only, `NRW' narrowed),
;;   and `line:col · scroll%'.
;; - Right (`mode-line-format-right-align'): `Mode · lsp' (plus capture/sheet/
;;   words context), cached VC `branch +', and bare Flymake counts (`✓' / `E W').

;;; Faces

(defface deus-line-buffer-name
  '((t :weight semibold))
  "Face for the buffer name in an active `deus-line'.")

(defface deus-line-faded
  '((t :inherit shadow))
  "Face for secondary text and inactive elements in `deus-line'.")

(defface deus-line-faint
  '((t :inherit shadow))
  "Face for subtle prefixes, middot separators, and dimmed metadata in `deus-line'.")

(defface deus-line-symbol-faded
  '((t :inherit deus-line-faded))
  "Face for inactive Polygon Progression mode symbols in `deus-line'.")

(defface deus-line-italic-faded
  '((t :inherit deus-line-faded :slant italic))
  "Italic faded face for inactive VC branch names and metadata in `deus-line'.")

(defface deus-line-status-mod
  '((t :inherit error :weight bold))
  "Face for the ASCII modified buffer indicator `*' in `deus-line'.")

(defface deus-line-status-ro
  '((t :inherit deus-line-faint))
  "Face for the read-only indicator `RO' in `deus-line'.")

(defface deus-line-status-narrow
  '((t :inherit font-lock-type-face :weight semibold))
  "Face for the narrowed indicator `NRW' in `deus-line'.")

(defface deus-line-macro
  '((t :inherit error :weight bold))
  "Face for macro recording badge `REC' in `deus-line'.")

(defface deus-line-iedit
  '((t :inherit font-lock-constant-face :weight semibold))
  "Face for active iedit occurrence count in `deus-line'.")

(defface deus-line-meow-normal
  '((t :inherit font-lock-keyword-face))
  "Face for Meow Normal symbol `○' in `deus-line'.")

(defface deus-line-meow-insert
  '((t :inherit success))
  "Face for Meow Insert symbol `△' in `deus-line'.")

(defface deus-line-meow-motion
  '((t :inherit font-lock-type-face))
  "Face for Meow Motion symbol `□' in `deus-line'.")

(defface deus-line-meow-keypad
  '((t :inherit warning))
  "Face for Meow Keypad symbol `⬠' in `deus-line'.")

(defface deus-line-meow-beacon
  '((t :inherit font-lock-constant-face))
  "Face for Meow Beacon symbol `⬡' in `deus-line'.")

(defface deus-line-vc-branch
  '((t :inherit font-lock-keyword-face :slant italic))
  "Face for the VCS branch name in `deus-line'.")

(defface deus-line-vc-edited
  '((t :inherit warning :weight bold))
  "Face for VCS modified indicator `+' in `deus-line'.")

(defface deus-line-vc-conflict
  '((t :inherit font-lock-builtin-face :weight bold))
  "Face for VCS conflict/removed indicator `!' in `deus-line'.")

(defface deus-line-check-ok
  '((t :inherit success))
  "Face for clean Flymake check `✓' in `deus-line'.")

(defface deus-line-check-error
  '((t :inherit error :weight bold))
  "Face for Flymake error count in `deus-line'.")

(defface deus-line-check-warning
  '((t :inherit warning :weight bold))
  "Face for Flymake warning count in `deus-line'.")

(defface deus-line-check-note
  '((t :inherit font-lock-type-face))
  "Face for Flymake note count in `deus-line'.")

;;; Padding & Window State

(defconst deus-line--pad
  (propertize " " 'display '(space :width (0) :height (28) :ascent 78))
  "Zero-width vertical cushion giving the bar balanced top/bottom padding.")

(defun deus-line--active-p ()
  "Return non-nil when the current mode-line window and frame are active."
  (and (mode-line-window-selected-p)
       (not (eq (frame-focus-state) nil))))

(defun deus-line--face (face &optional active-only)
  "Return FACE when window is active, or `deus-line-faded' unless ACTIVE-ONLY."
  (if (deus-line--active-p)
      face
    (if active-only face 'deus-line-faded)))

(defun deus-line--symbol-face (face)
  "Return symbol FACE when window is active, or `deus-line-symbol-faded'."
  (if (deus-line--active-p) face 'deus-line-symbol-faded))

;;; Left Segments

(defun deus-line--meow ()
  "Render the active Meow state using Polygon Progression symbols."
  (pcase (and (bound-and-true-p meow-mode) (bound-and-true-p meow--current-state))
    ('normal (propertize "○" 'face (deus-line--symbol-face 'deus-line-meow-normal)))
    ('insert (propertize "△" 'face (deus-line--symbol-face 'deus-line-meow-insert)))
    ('motion (propertize "□" 'face (deus-line--symbol-face 'deus-line-meow-motion)))
    ('keypad (propertize "⬠" 'face (deus-line--symbol-face 'deus-line-meow-keypad)))
    ('beacon (propertize "⬡" 'face (deus-line--symbol-face 'deus-line-meow-beacon)))
    (_ (propertize "○" 'face 'deus-line-symbol-faded))))

(defun deus-line--live ()
  "Render transient macro recording (`REC') or iedit occurrence counts."
  (let ((macro (when defining-kbd-macro
                 (propertize " REC" 'face (deus-line--face 'deus-line-macro))))
        (iedit (when (and (bound-and-true-p iedit-mode)
                          (bound-and-true-p iedit-occurrences-overlays))
                 (propertize (format " ×%d" (length iedit-occurrences-overlays))
                             'face (deus-line--face 'deus-line-iedit)))))
    (concat (or macro "") (or iedit ""))))

(defvar-local deus-line--project-cache nil
  "Cached project directory name for the current buffer.")

(defvar-local deus-line--vc-cache nil
  "Cached `(BRANCH . VC-STATE)' cons cell for the current buffer.")

(defun deus-line--context-refresh (&rest _)
  "Refresh cached project name and VC branch/state off redisplay."
  (setq deus-line--project-cache
        (when-let* ((proj (ignore-errors (project-current nil))))
          (file-name-nondirectory (directory-file-name (project-root proj)))))
  (when-let* ((file (buffer-file-name (buffer-base-buffer))))
    (setq deus-line--vc-cache
          (when-let* ((backend (ignore-errors (vc-backend file))))
            (let* ((branch (or (and (eq backend 'Git)
                                    (require 'vc-git nil t)
                                    (fboundp 'vc-git--symbolic-ref)
                                    (vc-git--symbolic-ref file))
                               (and (boundp 'vc-mode)
                                    (stringp vc-mode)
                                    (string-match "[:@-]\\(.+\\)\\'" vc-mode)
                                    (match-string 1 vc-mode))
                               "HEAD"))
                   (st (ignore-errors (vc-state file backend))))
              (cons branch st))))))

(defun deus-line--dirvish-side-p ()
  "Return non-nil when the current window holds a `dirvish-side' sidebar."
  (and (derived-mode-p 'dired-mode)
       (or (string-prefix-p " *SIDE ::" (buffer-name))
           (eq (window-parameter nil 'window-side) 'left))))

(defun deus-line--buffer ()
  "Render `project/buffer' plus inline ASCII status suffix (`*', `RO', `NRW')."
  (let* ((active (deus-line--active-p))
         (side (deus-line--dirvish-side-p))
         (special (or side (derived-mode-p 'org-agenda-mode 'org-capture-mode)))
         (name (cond (side "Files")
                     ((derived-mode-p 'org-agenda-mode) "Agenda")
                     ((derived-mode-p 'org-capture-mode) "Capture")
                     (t (buffer-name))))
         (proj (and (not special)
                    deus-line--project-cache
                    (not (equal name deus-line--project-cache))
                    deus-line--project-cache))
         (prefix (if proj
                     (propertize (concat proj "/") 'face 'deus-line-faint)
                   ""))
         (suffix (concat
                  (if (buffer-narrowed-p)
                      (propertize " NRW" 'face (deus-line--face 'deus-line-status-narrow))
                    "")
                  (if (and buffer-read-only (not side))
                      (propertize " RO" 'face (deus-line--face 'deus-line-status-ro))
                    "")
                  (if (and (buffer-modified-p) (not buffer-read-only))
                      (propertize " *" 'face (deus-line--face 'deus-line-status-mod))
                    ""))))
    (concat prefix
            (propertize name 'face (if active 'deus-line-buffer-name 'deus-line-faded))
            suffix)))

(defun deus-line--position ()
  "Render `line:col · scroll%' coordinates or PDF page count."
  (let ((face (if (deus-line--active-p) 'deus-line-faded 'deus-line-faint)))
    (cond
     ((derived-mode-p 'pdf-view-mode)
      (when-let* ((cur (ignore-errors (pdf-view-current-page)))
                  (total (ignore-errors (pdf-cache-number-of-pages))))
        (propertize (format "  Page %d/%d" cur total) 'face face)))
     ((or (derived-mode-p 'org-agenda-mode 'org-capture-mode)
          (deus-line--dirvish-side-p))
      "")
     (t
      (let ((coord (string-trim (format-mode-line "%l:%c")))
            (scroll (string-trim (format-mode-line "%p"))))
        (concat "  "
                (propertize coord 'face face)
                (propertize " · " 'face 'deus-line-faint)
                (propertize scroll 'face face)))))))

;;; Right Segments

(defun deus-line--major-mode ()
  "Render concise major-mode label without minor lighter suffixes."
  (let* ((raw (string-trim (format-mode-line mode-name)))
         (clean (car (split-string raw "/")))
         (label (if (equal clean "Emacs-Lisp") "Elisp" clean))
         (face (if (deus-line--active-p) 'deus-line-faded 'deus-line-faint)))
    (unless (string-empty-p label)
      (propertize label 'face face))))

(defun deus-line--vc ()
  "Render clean italic `branch' plus subtle `+'/`!' state marker."
  (when-let* ((entry (or deus-line--vc-cache
                         (and (buffer-file-name)
                              (stringp (bound-and-true-p vc-mode))
                              (progn (deus-line--context-refresh) deus-line--vc-cache)))))
    (let* ((branch (car entry))
           (st (cdr entry))
           (active (deus-line--active-p))
           (tag (cond
                 ((memq st '(conflict removed missing))
                  (propertize " !" 'face (if active 'deus-line-vc-conflict 'deus-line-faint)))
                 ((memq st '(edited added needs-update needs-merge))
                  (propertize " +" 'face (if active 'deus-line-vc-edited 'deus-line-faint)))
                 (t ""))))
      (concat (propertize branch 'face (if active 'deus-line-vc-branch 'deus-line-italic-faded))
              tag))))

(defun deus-line--flymake ()
  "Render `lambda-line'-style bare Flymake counts, or green `✓' when clean."
  (when (bound-and-true-p flymake-mode)
    (let ((errs 0) (warns 0) (notes 0)
          (active (deus-line--active-p))
          parts)
      (dolist (diag (flymake-diagnostics))
        (pcase (flymake-diagnostic-type diag)
          ((or :error 'eglot-error 'flymake-error) (cl-incf errs))
          ((or :warning 'eglot-warning 'flymake-warning) (cl-incf warns))
          (_ (cl-incf notes))))
      (when (> errs 0)
        (push (propertize (number-to-string errs)
                          'face (if active 'deus-line-check-error 'deus-line-faded))
              parts))
      (when (> warns 0)
        (push (propertize (number-to-string warns)
                          'face (if active 'deus-line-check-warning 'deus-line-faded))
              parts))
      (when (> notes 0)
        (push (propertize (number-to-string notes)
                          'face (if active 'deus-line-check-note 'deus-line-faded))
              parts))
      (if parts
          (string-join (nreverse parts) " ")
        (propertize "✓" 'face (if active 'deus-line-check-ok 'deus-line-faint))))))

(defun deus-line--capture-hint ()
  "Render save/cancel keys inside `org-capture-mode'."
  (when (derived-mode-p 'org-capture-mode)
    (propertize "C-c C-c save · C-c C-k cancel" 'face 'deus-line-italic-faded)))

(defun deus-line--sheet ()
  "Render the active worksheet tab name and index in `deus-sheet-mode'."
  (when (bound-and-true-p deus-sheet-current)
    (let* ((names (bound-and-true-p deus-sheet-names))
           (idx (and names (cl-position deus-sheet-current names :test #'equal)))
           (label (if (and idx (> (length names) 1))
                      (format "%s [%d/%d]" deus-sheet-current (1+ idx) (length names))
                    deus-sheet-current)))
      (propertize label 'face 'deus-line-faint))))

(defun deus-line--words ()
  "Render Org/Markdown word count and writing goal progress when non-empty."
  (when (and (derived-mode-p 'org-mode 'markdown-mode)
             (fboundp 'deus-modeline-words))
    (let ((words (deus-modeline-words)))
      (unless (string-empty-p words) words))))

(defun deus-line--lsp ()
  "Render subtle `lsp' marker when managed by Eglot."
  (when (bound-and-true-p eglot--managed-mode)
    (propertize "lsp" 'face 'deus-line-faint)))

(defun deus-line--right ()
  "Join right-side `deus-line' context (`Mode · lsp'), VC, and Flymake."
  (if (deus-line--dirvish-side-p)
      (propertize "? help" 'face 'deus-line-faint)
    (let* ((non-empty (lambda (s) (and s (not (string-empty-p s)))))
           (ctx-items (seq-filter non-empty
                                  (list (deus-line--capture-hint)
                                        (deus-line--sheet)
                                        (deus-line--words)
                                        (deus-line--major-mode)
                                        (deus-line--lsp))))
           (ctx (when ctx-items
                  (string-join ctx-items (propertize " · " 'face 'deus-line-faint))))
           (groups (seq-filter non-empty
                               (list ctx (deus-line--vc) (deus-line--flymake)))))
      (if groups
          (string-join groups "  ")
        ""))))

(defconst deus-line--format
  `("  "
    ,deus-line--pad
    (:eval (deus-line--meow))
    (:eval (deus-line--live))
    "  "
    (:eval (deus-line--buffer))
    (:eval (deus-line--position))
    "  "
    mode-line-format-right-align
    (:eval (deus-line--right))
    "  ")
  "Compiled `mode-line-format' specification for `deus-line-mode'.")

(defun deus-line--refresh-focus (&rest _)
  "Redraw mode-lines when frame focus changes."
  (force-mode-line-update t))

;;;###autoload
(define-minor-mode deus-line-mode
  "Toggle `deus-line', the Lambda × Mood balanced mode-line for DeusEmachina."
  :global t
  :group 'mode-line
  (if deus-line-mode
      (progn
        (line-number-mode 1)
        (column-number-mode 1)
        (setq-default mode-line-format deus-line--format)
        (dolist (buf (buffer-list))
          (with-current-buffer buf
            (deus-line--context-refresh)
            (when (and (local-variable-p 'mode-line-format) mode-line-format)
              (setq mode-line-format deus-line--format))))
        (add-hook 'find-file-hook #'deus-line--context-refresh)
        (add-hook 'after-save-hook #'deus-line--context-refresh)
        (add-hook 'vc-checkin-hook #'deus-line--context-refresh)
        (add-hook 'dired-mode-hook #'deus-line--context-refresh)
        (with-eval-after-load 'magit
          (add-hook 'magit-post-refresh-hook #'deus-line--context-refresh))
        (add-function :after after-focus-change-function #'deus-line--refresh-focus)
        (dolist (hook '(embark-collect-mode-hook pdf-annot-list-mode-hook))
          (add-hook hook #'mode-line-invisible-mode))
        (force-mode-line-update t))
    (remove-hook 'find-file-hook #'deus-line--context-refresh)
    (remove-hook 'after-save-hook #'deus-line--context-refresh)
    (remove-hook 'vc-checkin-hook #'deus-line--context-refresh)
    (remove-hook 'dired-mode-hook #'deus-line--context-refresh)
    (remove-hook 'magit-post-refresh-hook #'deus-line--context-refresh)
    (remove-function after-focus-change-function #'deus-line--refresh-focus)
    (force-mode-line-update t)))

(deus-line-mode 1)

(provide 'deus-line)
;;; deus-line.el ends here
