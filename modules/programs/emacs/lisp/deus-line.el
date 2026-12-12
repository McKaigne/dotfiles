;;; deus-line.el -*- lexical-binding: t -*-

;;; Deus Line — Polygon Progression × mood-line × lambda-line

;; Native minimal mode-line for DeusEmachina:
;; - Surface (`ui.el`): calm lifted `bg-dim' strip on the active window with
;;   generous vertical breathing room via invisible `raise' cushions and zero
;;   borders; unfocused splits recede onto `bg-main'.
;; - Left: Polygon Progression Meow state (`○' normal, `△' motion, `□' insert,
;;   `⬠' keypad, `⬡' beacon), transient macro/iedit badges (`◉' / `×N'), buffer
;;   name with inline status suffix (`*' / `⊘' / `◩'), and italic position.
;; - Right (`mode-line-format-right-align'): sheet/words/LSP context, cached VC
;;   branch (`⟐ branch' + `◦'/`≠'), and bare Flymake counts (`✓' or `E W').

;;; Faces

(defface deus-line-buffer-name
  '((t :weight semibold))
  "Face for the buffer name in an active `deus-line'.")

(defface deus-line-faded
  '((t :inherit shadow))
  "Face for secondary and inactive elements in `deus-line'.")

(defface deus-line-symbol-faded
  '((t :inherit deus-line-faded))
  "Face for inactive Polygon Progression symbols in `deus-line'.")

(defface deus-line-italic-faded
  '((t :inherit deus-line-faded :slant italic))
  "Italic faded face for positions and metadata in `deus-line'.")

(defface deus-line-status-mod
  '((t :inherit error :weight semibold))
  "Face for the ASCII modified buffer indicator `*' in `deus-line'.")

(defface deus-line-status-ro
  '((t :inherit deus-line-faded))
  "Face for the read-only slash circle `⊘' in `deus-line'.")

(defface deus-line-status-narrow
  '((t :inherit font-lock-type-face))
  "Face for the narrowed square `◩' in `deus-line'.")

(defface deus-line-macro
  '((t :inherit error))
  "Face for macro recording badge `◉' in `deus-line'.")

(defface deus-line-iedit
  '((t :inherit font-lock-constant-face :weight semibold))
  "Face for active iedit occurrence count in `deus-line'.")

(defface deus-line-meow-normal
  '((t :inherit font-lock-keyword-face))
  "Face for Meow Normal symbol `○' in `deus-line'.")

(defface deus-line-meow-insert
  '((t :inherit success))
  "Face for Meow Insert symbol `□' in `deus-line'.")

(defface deus-line-meow-motion
  '((t :inherit font-lock-type-face))
  "Face for Meow Motion symbol `△' in `deus-line'.")

(defface deus-line-meow-keypad
  '((t :inherit warning))
  "Face for Meow Keypad symbol `⬠' in `deus-line'.")

(defface deus-line-meow-beacon
  '((t :inherit font-lock-constant-face))
  "Face for Meow Beacon symbol `⬡' in `deus-line'.")

(defface deus-line-vc-symbol
  '((t :inherit font-lock-keyword-face))
  "Face for the VCS branch symbol `⟐' in `deus-line'.")

(defface deus-line-vc-branch
  '((t :inherit font-lock-keyword-face :slant italic))
  "Face for the VCS branch name in `deus-line'.")

(defface deus-line-vc-edited
  '((t :inherit warning))
  "Face for VCS modified indicator `◦' in `deus-line'.")

(defface deus-line-vc-conflict
  '((t :inherit font-lock-builtin-face))
  "Face for VCS conflict/removed indicator `≠' in `deus-line'.")

(defface deus-line-check-ok
  '((t :inherit deus-line-faded))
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
    ('insert (propertize "□" 'face (deus-line--symbol-face 'deus-line-meow-insert)))
    ('motion (propertize "△" 'face (deus-line--symbol-face 'deus-line-meow-motion)))
    ('keypad (propertize "⬠" 'face (deus-line--symbol-face 'deus-line-meow-keypad)))
    ('beacon (propertize "⬡" 'face (deus-line--symbol-face 'deus-line-meow-beacon)))
    (_ (propertize "○" 'face 'deus-line-symbol-faded))))

(defun deus-line--live ()
  "Render transient macro recording or iedit occurrence counts when active."
  (let ((macro (when defining-kbd-macro
                 (concat " " (propertize "◉" 'face (deus-line--symbol-face 'deus-line-macro)))))
        (iedit (when (and (bound-and-true-p iedit-mode)
                          (bound-and-true-p iedit-occurrences-overlays))
                 (propertize (format " ×%d" (length iedit-occurrences-overlays))
                             'face (deus-line--face 'deus-line-iedit)))))
    (concat (or macro "") (or iedit ""))))

(defun deus-line--buffer ()
  "Render buffer name plus minimal inline state suffix (`*', `⊘', `◩')."
  (let* ((active (deus-line--active-p))
         (name (cond ((derived-mode-p 'org-agenda-mode) "Agenda")
                     ((derived-mode-p 'org-capture-mode) "Capture")
                     (t (buffer-name))))
         (suffix (concat
                  (if (buffer-narrowed-p)
                      (concat " " (propertize "◩" 'face (deus-line--symbol-face 'deus-line-status-narrow)))
                    "")
                  (if buffer-read-only
                      (concat " " (propertize "⊘" 'face (deus-line--symbol-face 'deus-line-status-ro)))
                    "")
                  (if (and (buffer-modified-p) (not buffer-read-only))
                      (concat " " (propertize "*" 'face (deus-line--face 'deus-line-status-mod)))
                    ""))))
    (concat (propertize name 'face (if active 'deus-line-buffer-name 'deus-line-faded))
            suffix)))

(defun deus-line--position ()
  "Render cursor coordinates and scroll percentage, or PDF page count."
  (cond
   ((derived-mode-p 'pdf-view-mode)
    (when-let* ((cur (ignore-errors (pdf-view-current-page)))
                (total (ignore-errors (pdf-cache-number-of-pages))))
      (propertize (format "  Page %d/%d" cur total) 'face 'deus-line-italic-faded)))
   ((derived-mode-p 'org-agenda-mode 'org-capture-mode)
    "")
   (t
    (propertize (concat "  " (string-trim (format-mode-line "%l:%c  %p")))
                'face 'deus-line-italic-faded))))

;;; Right Segments

(defvar-local deus-line--vc-cache nil
  "Cached `(BRANCH . VC-STATE)' cons cell for the current buffer.")

(defun deus-line--vc-refresh (&rest _)
  "Refresh cached VC branch and state without running subprocesses on redisplay."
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

(defun deus-line--vc ()
  "Render Polygon-style `⟐ branch' with subtle dirty/conflict indicators."
  (when-let* ((entry (or deus-line--vc-cache
                         (and (buffer-file-name)
                              (stringp (bound-and-true-p vc-mode))
                              (deus-line--vc-refresh)))))
    (let* ((branch (car entry))
           (st (cdr entry))
           (active (deus-line--active-p))
           (tag (cond
                 ((memq st '(conflict removed missing))
                  (concat " " (propertize "≠" 'face (deus-line--symbol-face 'deus-line-vc-conflict))))
                 ((memq st '(edited added needs-update needs-merge))
                  (concat " " (propertize "◦" 'face (deus-line--symbol-face 'deus-line-vc-edited))))
                 (t ""))))
      (concat (propertize "⟐" 'face (deus-line--symbol-face 'deus-line-vc-symbol))
              " "
              (propertize branch 'face (if active 'deus-line-vc-branch 'deus-line-italic-faded))
              tag))))

(defun deus-line--flymake ()
  "Render `lambda-line'-style bare Flymake counts, or quiet `✓' when clean."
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
        (propertize "✓" 'face (deus-line--symbol-face 'deus-line-check-ok))))))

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
      (propertize label 'face 'deus-line-italic-faded))))

(defun deus-line--words ()
  "Render Org/Markdown word count and writing goal progress when non-empty."
  (when (and (derived-mode-p 'org-mode 'markdown-mode)
             (fboundp 'deus-modeline-words))
    (let ((words (deus-modeline-words)))
      (unless (string-empty-p words) words))))

(defun deus-line--lsp ()
  "Render subtle `lsp' marker when managed by Eglot."
  (when (bound-and-true-p eglot--managed-mode)
    (propertize "lsp" 'face 'deus-line-italic-faded)))

(defun deus-line--right ()
  "Join active right-side `deus-line' segments with calm two-space separation."
  (let ((items (seq-remove (lambda (s) (or (null s) (string-empty-p s)))
                           (list (deus-line--capture-hint)
                                 (deus-line--sheet)
                                 (deus-line--words)
                                 (deus-line--lsp)
                                 (deus-line--vc)
                                 (deus-line--flymake)))))
    (if items
        (string-join items "  ")
      "")))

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
  "Toggle `deus-line', the Polygon-Progression minimal mode-line for DeusEmachina."
  :global t
  :group 'mode-line
  (if deus-line-mode
      (progn
        (line-number-mode 1)
        (column-number-mode 1)
        (setq-default mode-line-format deus-line--format)
        (dolist (buf (buffer-list))
          (with-current-buffer buf
            (deus-line--vc-refresh)
            (when (and (local-variable-p 'mode-line-format) mode-line-format)
              (setq mode-line-format deus-line--format))))
        (add-hook 'find-file-hook #'deus-line--vc-refresh)
        (add-hook 'after-save-hook #'deus-line--vc-refresh)
        (add-hook 'vc-checkin-hook #'deus-line--vc-refresh)
        (with-eval-after-load 'magit
          (add-hook 'magit-post-refresh-hook #'deus-line--vc-refresh))
        (add-function :after after-focus-change-function #'deus-line--refresh-focus)
        (dolist (hook '(embark-collect-mode-hook pdf-annot-list-mode-hook))
          (add-hook hook #'mode-line-invisible-mode))
        (force-mode-line-update t))
    (remove-hook 'find-file-hook #'deus-line--vc-refresh)
    (remove-hook 'after-save-hook #'deus-line--vc-refresh)
    (remove-hook 'vc-checkin-hook #'deus-line--vc-refresh)
    (remove-hook 'magit-post-refresh-hook #'deus-line--vc-refresh)
    (remove-function after-focus-change-function #'deus-line--refresh-focus)
    (force-mode-line-update t)))

(deus-line-mode 1)

(provide 'deus-line)
;;; deus-line.el ends here
