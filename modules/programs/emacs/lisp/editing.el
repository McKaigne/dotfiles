;;; editing.el -*- lexical-binding: t -*-

(setq display-line-numbers-type 'relative
      comment-auto-fill-only-comments t)
(setq-default display-fill-column-indicator-character ?│)
(add-hook 'prog-mode-hook #'display-line-numbers-mode)
(add-hook 'prog-mode-hook #'auto-fill-mode)

(setq-default fringe-indicator-alist
              (cons '(continuation nil nil)
                    (assq-delete-all 'continuation
                                     (copy-sequence (default-value 'fringe-indicator-alist)))))

(defun deus-wrap-indent-prefix (width)
  "Return a WIDTH-column prefix with `indent-bars' guides when active."
  (if (and (bound-and-true-p indent-bars-mode)
           (bound-and-true-p indent-bars-style)
           (fboundp 'indent-bars--blank-string)
           (integerp indent-bars--offset)
           (integerp indent-bars-spacing)
           (> indent-bars-spacing 0)
           (> width indent-bars--offset))
      (let ((nbars (1+ (/ (- width indent-bars--offset 1) indent-bars-spacing))))
        (indent-bars--blank-string indent-bars-style indent-bars--offset nbars 1 nil width))
    (propertize " " 'display `(space :width (,width . width)))))

(defun deus-wrap-marker (prefix)
  "Start the wrapped part of a code line at PREFIX with indent guides and a faint ↳."
  (let ((marker (propertize "↳ " 'face 'deus-faded)))
    (cond ((not (derived-mode-p 'prog-mode)) prefix)
          ((numberp prefix)
           (concat (if (> prefix 0) (deus-wrap-indent-prefix prefix) "") marker))
          ((stringp prefix)
           (let ((w (string-width prefix)))
             (if (and (> w 0) (string-blank-p prefix))
                 (concat (deus-wrap-indent-prefix w) marker)
               (concat prefix marker))))
          (t prefix))))

(advice-add 'visual-wrap--adjust-prefix :filter-return #'deus-wrap-marker)

(defun deus-code-wrap ()
  "Wrap long code lines at word boundaries, indented, with a ↳ marker."
  (setq-local word-wrap t
              wrap-prefix (propertize "↳ " 'face 'deus-faded))
  (visual-wrap-prefix-mode 1))

(add-hook 'prog-mode-hook #'deus-code-wrap)

(defun deus-detect-indent-tabs ()
  "Indent with tabs when most indented lines in the buffer already do."
  (save-excursion
    (goto-char (point-min))
    (let ((tabs 0) (spaces 0))
      (while (and (< (+ tabs spaces) 200)
                  (re-search-forward "^\\(?:\\(\t\\)\\|  \\)" nil t))
        (if (match-beginning 1) (setq tabs (1+ tabs)) (setq spaces (1+ spaces))))
      (when (> tabs spaces)
        (setq-local indent-tabs-mode t)))))

(add-hook 'prog-mode-hook #'deus-detect-indent-tabs -50)
(add-hook 'conf-mode-hook #'deus-detect-indent-tabs -50)

(defun meow-setup ()
  "Meow's QWERTY layout, from its documentation."
  (setq meow-cheatsheet-layout meow-cheatsheet-layout-qwerty)
  (meow-motion-define-key
   '("j" . meow-next)
   '("k" . meow-prev))
  (meow-leader-define-key
   '("1" . meow-digit-argument)
   '("2" . meow-digit-argument)
   '("3" . meow-digit-argument)
   '("4" . meow-digit-argument)
   '("5" . meow-digit-argument)
   '("6" . meow-digit-argument)
   '("7" . meow-digit-argument)
   '("8" . meow-digit-argument)
   '("9" . meow-digit-argument)
   '("0" . meow-digit-argument))
  (meow-normal-define-key
   '("0" . meow-expand-0)
   '("9" . meow-expand-9)
   '("8" . meow-expand-8)
   '("7" . meow-expand-7)
   '("6" . meow-expand-6)
   '("5" . meow-expand-5)
   '("4" . meow-expand-4)
   '("3" . meow-expand-3)
   '("2" . meow-expand-2)
   '("1" . meow-expand-1)
   '("-" . negative-argument)
   '(";" . meow-reverse)
   '("," . meow-inner-of-thing)
   '("." . meow-bounds-of-thing)
   '("[" . meow-beginning-of-thing)
   '("]" . meow-end-of-thing)
   '("a" . meow-append)
   '("A" . meow-open-below)
   '("b" . meow-back-word)
   '("B" . meow-back-symbol)
   '("c" . deus-change)
   '("d" . deus-delete)
   '("D" . meow-backward-delete)
   '("e" . meow-next-word)
   '("E" . meow-next-symbol)
   '("f" . meow-find)
   '("g" . meow-cancel-selection)
   '("G" . meow-grab)
   '("h" . meow-left)
   '("H" . meow-left-expand)
   '("i" . meow-insert)
   '("I" . meow-open-above)
   '("j" . meow-next)
   '("J" . meow-next-expand)
   '("k" . meow-prev)
   '("K" . meow-prev-expand)
   '("l" . meow-right)
   '("L" . meow-right-expand)
   '("m" . meow-join)
   '("n" . meow-search)
   '("o" . meow-block)
   '("O" . meow-to-block)
   '("p" . meow-yank)
   '("q" . meow-quit)
   '("Q" . meow-goto-line)
   '("r" . meow-replace)
   '("R" . meow-swap-grab)
   '("s" . meow-kill)
   '("t" . meow-till)
   '("u" . meow-undo)
   '("U" . meow-undo-in-selection)
   '("v" . meow-visit)
   '("w" . meow-mark-word)
   '("W" . meow-mark-symbol)
   '("x" . meow-line)
   '("X" . meow-goto-line)
   '("y" . meow-save)
   '("Y" . meow-sync-grab)
   '("z" . meow-pop-selection)
   '("'" . repeat)))

(defun deus-delete ()
  "Delete the selection and save it to the kill ring, as in Helix."
  (interactive)
  (if (region-active-p)
      (let ((select-enable-clipboard meow-use-clipboard))
        (kill-region (region-beginning) (region-end)))
    (meow-delete)))

(defun deus-change ()
  "Change the selection and save it to the kill ring, as in Helix."
  (interactive)
  (if (region-active-p) (meow-change-save) (meow-change)))

(defun deus-beacon-change ()
  "Change at every beacon cursor, as `deus-change' does at one."
  (interactive)
  (if (region-active-p) (meow-beacon-change-save) (meow-beacon-change-char)))

(defun deus-beacon-delete ()
  "Delete at every beacon selection, as `deus-delete' does at one."
  (interactive)
  (if (region-active-p) (meow-beacon-kill-delete) (meow-beacon-noop)))

(defconst deus-surround-pairs '((?\( . ?\)) (?\[ . ?\]) (?\{ . ?\}) (?< . ?>)))
(defconst deus-surround-spaced '(?\( ?\[ ?\{))

(defun deus-surround-pair (char)
  "Return (OPEN . CLOSE), the characters of the pair CHAR opens or closes."
  (or (assq char deus-surround-pairs)
      (when-let* ((pair (rassq char deus-surround-pairs)))
        (cons (car pair) (cdr pair)))
      (cons char char)))

(defun deus-surround-strings (char)
  "Return (OPEN . CLOSE), the strings that wrap a selection for CHAR.
t asks for an HTML tag, f for a function name and b gives bold markup."
  (pcase char
    (?t (let* ((tag (string-trim (read-string "Tag: ")))
               (name (car (split-string tag))))
          (when (string-empty-p tag) (user-error "No tag given"))
          (cons (format "<%s>" tag) (format "</%s>" name))))
    (?f (cons (concat (read-string "Function: ") "(") ")"))
    (?b (if (derived-mode-p 'org-mode) '("*" . "*") '("**" . "**")))
    (_ (let ((pair (deus-surround-pair char)))
         (if (memq char deus-surround-spaced)
             (cons (string (car pair) ?\s) (string ?\s (cdr pair)))
           (cons (string (car pair)) (string (cdr pair))))))))

(defun deus-surround-pair-p (open close)
  "Return non-nil when the characters OPEN and CLOSE form a pair."
  (and open close
       (equal (deus-surround-pair open) (cons open close))
       (or (assq open deus-surround-pairs)
           (string-match-p "[[:punct:]]" (string open)))))

(defun deus-surround-matches-p (open close)
  "Return non-nil when the characters at OPEN and CLOSE pair up around balanced text.
Brackets the syntax table knows are matched with it, which skips strings and comments."
  (let ((left (char-after open))
        (right (char-after close)))
    (and (deus-surround-pair-p left right)
         (cond ((eq left right))
               ((eq (char-syntax left) ?\()
                (eq (ignore-errors (scan-lists open 1 0)) (1+ close)))
               (t (let ((depth 0))
                    (save-excursion
                      (goto-char (1+ open))
                      (while (and (>= depth 0) (< (point) close))
                        (cond ((eq (char-after) left) (setq depth (1+ depth)))
                              ((eq (char-after) right) (setq depth (1- depth))))
                        (forward-char))
                      (zerop depth))))))))

(defun deus-surround-bounds ()
  "Return (OPEN . CLOSE), the pair at the ends of or around the selection.
The pair may sit one space away from the selection on both sides."
  (unless (region-active-p) (user-error "Select a pair first"))
  (let ((beg (region-beginning))
        (end (region-end)))
    (cond ((and (< beg (1- end)) (deus-surround-matches-p beg (1- end)))
           (cons beg (1- end)))
          ((and (> beg (point-min)) (< end (point-max))
                (deus-surround-matches-p (1- beg) end))
           (cons (1- beg) end))
          ((and (> beg (1+ (point-min))) (< (1+ end) (point-max))
                (eq (char-before beg) ?\s) (eq (char-after end) ?\s)
                (deus-surround-matches-p (- beg 2) (1+ end)))
           (cons (- beg 2) (1+ end)))
          (t (user-error "Selection is not inside or around a pair")))))

(defun deus-surround-everywhere (function)
  "Call FUNCTION on the selection, then on every beacon selection."
  (funcall function)
  (when (bound-and-true-p meow-beacon-mode)
    (meow--beacon-apply-command (lambda () (interactive) (funcall function)))))

(defun deus-surround-insert (strings)
  "Wrap the selection in STRINGS, (OPEN . CLOSE), keeping it selected."
  (unless (region-active-p) (user-error "Select something first"))
  (let ((beg (region-beginning))
        (end (region-end))
        (forward (> (point) (mark)))
        (shift (length (car strings))))
    (goto-char end)
    (insert (cdr strings))
    (goto-char beg)
    (insert (car strings))
    (set-mark (if forward (+ beg shift) (+ end shift)))
    (goto-char (if forward (+ end shift) (+ beg shift)))))

(defun deus-surround-replace (strings)
  "Replace the pair of the selection, and any inner spaces it has, with STRINGS.
Delete the pair when STRINGS is nil."
  (let* ((bounds (deus-surround-bounds))
         (open (car bounds))
         (close (cdr bounds))
         (padded (and (< (+ open 2) close)
                      (eq (char-after (1+ open)) ?\s)
                      (eq (char-before close) ?\s)))
         (start (copy-marker (point) (> (point) (mark))))
         (other (copy-marker (mark) (> (mark) (point)))))
    (save-excursion
      (goto-char close)
      (delete-region (if padded (1- close) close) (1+ close))
      (when strings (insert (cdr strings)))
      (goto-char open)
      (delete-region open (if padded (+ open 2) (1+ open)))
      (when strings (insert (car strings))))
    (set-mark other)
    (goto-char start)
    (set-marker start nil)
    (set-marker other nil)))

(defun deus-surround-wrap (char)
  "Wrap the selection in the pair CHAR opens or closes.
An opening bracket adds inner spaces, a closing one doesn't; t, f and b
wrap in a tag, a function call or bold markup."
  (interactive (list (read-char "Wrap in: ")))
  (let ((strings (deus-surround-strings char)))
    (deus-surround-everywhere (lambda () (deus-surround-insert strings)))))

(defun deus-surround-delete ()
  "Delete the pair at the ends of or just around the selection."
  (interactive)
  (deus-surround-everywhere (lambda () (deus-surround-replace nil))))

(defun deus-surround-change (char)
  "Replace the pair of the selection with the pair CHAR opens or closes."
  (interactive (list (read-char "Change pair to: ")))
  (let ((strings (deus-surround-strings char)))
    (deus-surround-everywhere (lambda () (deus-surround-replace strings)))))

(use-package meow
  :demand t
  :custom
  (meow-use-clipboard t)
  (meow-use-dynamic-face-color nil)
  (meow-cheatsheet-physical-layout meow-cheatsheet-physical-layout-ansi)
  (meow-expand-hint-remove-delay 1.5)
  (meow-keypad-describe-delay 0.4)
  :config
  (meow-setup)
  (setq meow--kbd-raise-sexp #'raise-sexp
        meow--kbd-join-sexp #'ignore
        meow-cursor-type-normal 'box
        meow-cursor-type-insert 'bar
        meow-cursor-type-motion 'box
        meow-cursor-type-keypad 'box
        meow-cursor-type-beacon 'box)
  (dolist (entry '((ghostel-mode . insert)
                   (agent-shell-mode . insert)
                   (eshell-mode . insert)
                   (deus-splash-mode . motion)
                   (dired-mode . motion)
                   (help-mode . motion)
                   (helpful-mode . motion)
                   (magit-mode . motion)
                   (org-agenda-mode . motion)
                   (eww-mode . motion)
                   (image-mode . motion)
                   (doc-view-mode . motion)))
    (add-to-list 'meow-mode-state-list entry))
  (define-key meow-beacon-state-keymap [remap deus-change] #'deus-beacon-change)
  (define-key meow-beacon-state-keymap [remap deus-delete] #'deus-beacon-delete)
  (meow-thing-register 'angle '(pair ("<") (">")) '(pair ("<") (">")))
  (add-to-list 'meow-char-thing-table '(?< . angle))
  (meow-global-mode 1)
  (setq-default cursor-in-non-selected-windows 'hollow)
  (deus-quiet-faces))

(defun deus-tty-cursor-sequence (buffer)
  "Return the DECSCUSR escape sequence for BUFFER's current Meow state."
  (with-current-buffer buffer
    (if (bound-and-true-p meow-insert-mode)
        "\e[6 q"  ; steady bar
      "\e[2 q"))) ; steady block

(defun deus-tty-update-cursor (&optional frame)
  "Sync the terminal cursor shape to Meow's state on TTY FRAME."
  (let* ((frame (if (framep frame) frame (selected-frame)))
         (tty (and (frame-live-p frame) (not (display-graphic-p frame)) (frame-terminal frame))))
    (when (and tty (terminal-live-p tty))
      (let ((seq (deus-tty-cursor-sequence (window-buffer (frame-selected-window frame)))))
        (unless (equal (terminal-parameter tty 'deus-tty-cursor) seq)
          (set-terminal-parameter tty 'deus-tty-cursor seq)
          (send-string-to-terminal seq tty))))))

(defun deus-tty-reset-cursor (&optional frame)
  "Restore the terminal's default cursor shape when closing a TTY FRAME."
  (let* ((frame (if (framep frame) frame (selected-frame)))
         (tty (and (frame-live-p frame) (not (display-graphic-p frame)) (frame-terminal frame))))
    (when (and tty (terminal-live-p tty))
      (set-terminal-parameter tty 'deus-tty-cursor nil)
      (send-string-to-terminal "\e[0 q" tty))))

(dolist (hook '(meow-insert-enter-hook meow-insert-exit-hook
                meow-normal-mode-hook meow-motion-mode-hook
                meow-keypad-mode-hook meow-beacon-mode-hook))
  (add-hook hook #'deus-tty-update-cursor))
(add-hook 'window-selection-change-functions #'deus-tty-update-cursor)
(add-hook 'window-buffer-change-functions #'deus-tty-update-cursor)
(add-hook 'after-make-frame-functions #'deus-tty-update-cursor)
(add-hook 'delete-frame-functions #'deus-tty-reset-cursor)
(add-hook 'kill-emacs-hook #'deus-tty-reset-cursor)

(electric-pair-mode 1)
(delete-selection-mode 1)
(global-so-long-mode 1)

(use-package meow-tree-sitter
  :after meow
  :demand t
  :config
  (meow-tree-sitter-register-defaults))

(use-package move-text
  :commands (move-text-up move-text-down))

(use-package which-key
  :demand t
  :custom
  (which-key-idle-delay 0.35)
  (which-key-sort-order 'which-key-key-order-alpha)
  (which-key-add-column-padding 3)
  (which-key-max-description-length 32)
  (which-key-min-display-lines 3)
  (which-key-separator "  ·  ")
  (which-key-prefix-prefix "+ ")
  (which-key-show-prefix 'top)
  (which-key-side-window-max-height 0.5)
  :config
  (add-to-list 'which-key-replacement-alist
               '((nil . "\\`meow-digit-argument\\'") . t))
  (which-key-mode 1))

(defun deus-posframe-bottom-center (info)
  "Place the popup near the bottom, centered, as INFO describes.
That is 64 pixels up in a graphical frame and 2 rows up in a terminal."
  (cons (/ (- (plist-get info :parent-frame-width)
              (plist-get info :posframe-width))
           2)
        (- (plist-get info :parent-frame-height)
           (plist-get info :posframe-height)
           (if (display-graphic-p) 64 2))))

(defun deus-which-key-posframe-size (_)
  "Let the key popup grow to 45% of the frame tall and 75% wide."
  (cons (round (* (frame-height) 0.45))
        (round (* (frame-width) 0.75))))

(defun deus-which-key-posframe-pad (orig-fn act-popup-dim)
  "Trim excess empty lines, pad cleanly, and fit `which-key-posframe' to content."
  (let ((dim act-popup-dim))
    (when (buffer-live-p which-key--buffer)
      (with-current-buffer which-key--buffer
        (let ((inhibit-read-only t)
              (max-dim (deus-which-key-posframe-size nil))
              (lines 0)
              (max-w 0))
          (goto-char (point-min))
          (while (looking-at-p "^[ \t]*\n")
            (delete-region (point) (line-beginning-position 2)))
          (goto-char (point-max))
          (skip-chars-backward " \t\n")
          (delete-region (point) (point-max))
          (insert "\n")
          (goto-char (point-min))
          (while (not (eobp))
            (let ((w (string-width (buffer-substring-no-properties
                                    (line-beginning-position)
                                    (line-end-position)))))
              (setq max-w (max max-w w)
                    lines (1+ lines)))
            (forward-line 1))
          (goto-char (point-min))
          (insert "\n")
          (goto-char (point-max))
          (insert "\n")
          (setq dim (cons (min (+ (car max-dim) 2) (+ lines 2))
                          (min (+ (cdr max-dim) 2) (+ max-w 3)))))))
    (funcall orig-fn dim)))

(use-package which-key-posframe
  :after which-key
  :demand t
  :custom
  (which-key-posframe-poshandler #'deus-posframe-bottom-center)
  (which-key-posframe-border-width 1)
  (which-key-posframe-parameters `((left-fringe . 0) (right-fringe . 0)
                                   (internal-border-width . 1)
                                   (child-frame-border-width . 1)
                                   (alpha-background . ,deus-popup-alpha)))
  :config
  (face-spec-set 'which-key-posframe
                 `((t :background ,(modus-themes-get-color-value 'bg-dim)))
                 'face-override-spec)
  (face-spec-set 'which-key-posframe-border
                 `((t :background ,(modus-themes-get-color-value 'border)))
                 'face-override-spec)
  (which-key-posframe-mode 1)
  (setq which-key-custom-popup-max-dimensions-function
        #'deus-which-key-posframe-size)
  (advice-add 'which-key-posframe--show-buffer :around #'deus-which-key-posframe-pad)
  (advice-add 'which-key-posframe--show-buffer :filter-return #'deus-posframe-clean))

(defun deus-escape-quits-read (char)
  "Quit when CHAR, a key just read, is Esc; otherwise return CHAR."
  (if (memq char '(?\e escape)) (signal 'quit nil) char))

(advice-add 'read-char-exclusive :filter-return #'deus-escape-quits-read)
(advice-add 'read-char :filter-return #'deus-escape-quits-read)

(defun deus-escape-quits-events (fn &rest args)
  "Call FN with ARGS, quitting when Esc is read as an event."
  (advice-add 'read-event :filter-return #'deus-escape-quits-read)
  (unwind-protect (apply fn args)
    (advice-remove 'read-event #'deus-escape-quits-read)))

(with-eval-after-load 'ox
  (advice-add 'org-export--dispatch-action :around #'deus-escape-quits-events))

(defun deus-escape-insert ()
  "Close the completion popup and return to normal state."
  (interactive)
  (when (bound-and-true-p completion-in-region-mode)
    (corfu-quit))
  (when (meow-insert-mode-p)
    (meow-insert-exit)))

(defun deus-escape-normal ()
  "Cancel the selection, or close the documentation popup or the bottom popup."
  (interactive)
  (cond ((region-active-p) (meow-cancel-selection))
        ((and (fboundp 'eldoc-box-quit-frame)
              (bound-and-true-p eldoc-box--frame)
              (frame-visible-p eldoc-box--frame))
         (eldoc-box-quit-frame))
        ((deus-close-popups))))

(defun deus-escape-motion ()
  "Leave the tool buffer shown in this window."
  (interactive)
  (cond ((derived-mode-p 'deus-splash-mode) (deus-quit-dashboard))
        ((and (derived-mode-p 'dired-mode) (fboundp 'dirvish-curr) (dirvish-curr))
         (dirvish-quit))
        ((derived-mode-p 'org-agenda-mode) (org-agenda-quit))
        ((bound-and-true-p nano-agenda-mode) (nano-agenda-kill))
        ((region-active-p) (meow-cancel-selection))
        (t (quit-window))))

(keymap-set meow-insert-state-keymap "<escape>" #'deus-escape-insert)
(keymap-set meow-normal-state-keymap "<escape>" #'deus-escape-normal)
(keymap-set meow-motion-state-keymap "<escape>" #'deus-escape-motion)

(define-key function-key-map [escape] nil)
(keymap-global-set "<escape>" #'keyboard-quit)
(dolist (map (list minibuffer-local-map read-expression-map))
  (keymap-set map "<escape>" #'abort-minibuffers))
(keymap-set isearch-mode-map "<escape>" #'isearch-cancel)

(with-eval-after-load 'embark
  (keymap-set embark-general-map "<escape>" #'abort-recursive-edit))

(with-eval-after-load 'transient
  (keymap-set transient-map "<escape>" #'transient-quit-one))

(defun deus-fold-toggle ()
  "Toggle the fold at point according to the active mode."
  (interactive)
  (cond ((derived-mode-p 'org-mode) (org-cycle))
        ((derived-mode-p 'markdown-mode 'gfm-mode) (markdown-cycle))
        ((and (bound-and-true-p treesit-fold-mode) (treesit-fold-ready-p))
         (unless (treesit-fold-toggle)
           (when (bound-and-true-p outline-minor-mode)
             (ignore-errors (outline-cycle)))))
        ((bound-and-true-p outline-minor-mode) (ignore-errors (outline-cycle)))
        ((bound-and-true-p hs-minor-mode) (hs-toggle-hiding))))

(defun deus-fold-toggle-all ()
  "Toggle all folds in the current buffer according to the active mode."
  (interactive)
  (cond ((derived-mode-p 'org-mode) (org-shifttab))
        ((derived-mode-p 'markdown-mode 'gfm-mode) (markdown-shifttab))
        ((and (bound-and-true-p treesit-fold-mode) (treesit-fold-ready-p))
         (if (treesit-fold--overlays-in 'invisible 'treesit-fold)
             (treesit-fold-open-all)
           (treesit-fold-close-all)))
        ((bound-and-true-p outline-minor-mode) (outline-cycle-buffer))
        ((bound-and-true-p hs-minor-mode) (hs-toggle-all))))

(defun deus-fold-open-all ()
  "Open all folds in the current buffer according to the active mode."
  (interactive)
  (cond ((derived-mode-p 'org-mode) (org-fold-show-all))
        ((derived-mode-p 'markdown-mode 'gfm-mode) (markdown-show-all))
        ((and (bound-and-true-p treesit-fold-mode) (treesit-fold-ready-p))
         (treesit-fold-open-all))
        ((bound-and-true-p outline-minor-mode) (outline-show-all))
        ((bound-and-true-p hs-minor-mode) (hs-show-all))))

(defun deus-fold-close-all ()
  "Close all folds in the current buffer according to the active mode."
  (interactive)
  (cond ((derived-mode-p 'org-mode) (org-overview))
        ((derived-mode-p 'markdown-mode 'gfm-mode) (markdown-hide-body))
        ((and (bound-and-true-p treesit-fold-mode) (treesit-fold-ready-p))
         (treesit-fold-close-all))
        ((bound-and-true-p outline-minor-mode) (outline-hide-body))
        ((bound-and-true-p hs-minor-mode) (hs-hide-all))))

(defun deus-org-structural-p ()
  "Return non-nil when point is on an Org heading, list item, or table."
  (and (derived-mode-p 'org-mode)
       (or (org-at-heading-p) (org-at-item-p) (org-at-table-p))))

(defun deus-move-up ()
  "Move the structural element or line(s) up."
  (interactive)
  (if (and (not (use-region-p)) (deus-org-structural-p))
      (org-metaup)
    (call-interactively #'move-text-up)))

(defun deus-move-down ()
  "Move the structural element or line(s) down."
  (interactive)
  (if (and (not (use-region-p)) (deus-org-structural-p))
      (org-metadown)
    (call-interactively #'move-text-down)))

(defun deus-indent-shift (delta)
  "Shift the selected lines (or current line) by DELTA columns, keeping mark active."
  (let* ((active (use-region-p))
         (beg (save-excursion
                (goto-char (if active (region-beginning) (point)))
                (line-beginning-position)))
         (end (save-excursion
                (goto-char (if active (region-end) (point)))
                (if (and active (bolp) (> (point) beg))
                    (point)
                  (line-beginning-position 2)))))
    (indent-rigidly beg end delta)
    (when active
      (setq deactivate-mark nil))))

(defun deus-indent-right ()
  "Demote Org heading/item, or indent selection/line by `tab-width'."
  (interactive)
  (if (and (not (use-region-p))
           (derived-mode-p 'org-mode)
           (or (org-at-heading-p) (org-at-item-p)))
      (org-metaright)
    (deus-indent-shift tab-width)))

(defun deus-indent-left ()
  "Promote Org heading/item, or dedent selection/line by `tab-width'."
  (interactive)
  (if (and (not (use-region-p))
           (derived-mode-p 'org-mode)
           (or (org-at-heading-p) (org-at-item-p)))
      (org-metaleft)
    (deus-indent-shift (- tab-width))))

(defun deus-next-defun ()
  "Jump to the start of the next function or Org heading."
  (interactive)
  (if (derived-mode-p 'org-mode)
      (org-next-visible-heading 1)
    (beginning-of-defun -1)))

(defun deus-prev-defun ()
  "Jump to the start of the previous function or Org heading."
  (interactive)
  (if (derived-mode-p 'org-mode)
      (org-previous-visible-heading 1)
    (beginning-of-defun 1)))
