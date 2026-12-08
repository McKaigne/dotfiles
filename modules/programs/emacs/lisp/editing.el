;;; editing.el -*- lexical-binding: t -*-

(setq display-line-numbers-type 'relative)
(add-hook 'prog-mode-hook #'display-line-numbers-mode)

(setq-default fringe-indicator-alist
              (cons '(continuation nil nil)
                    (assq-delete-all 'continuation
                                     (copy-sequence (default-value 'fringe-indicator-alist)))))

(defun nixmacs-wrap-marker (prefix)
  "Start the wrapped part of a code line at PREFIX with a faint ↳."
  (let ((marker (propertize "↳ " 'face 'nixmacs-faded)))
    (cond ((not (derived-mode-p 'prog-mode)) prefix)
          ((numberp prefix)
           (concat (propertize " " 'display `(space :width (,prefix . width))) marker))
          ((stringp prefix) (concat prefix marker))
          (t prefix))))

(advice-add 'visual-wrap--adjust-prefix :filter-return #'nixmacs-wrap-marker)

(defun nixmacs-code-wrap ()
  "Wrap long code lines at word boundaries, indented, with a ↳ marker."
  (setq-local word-wrap t
              wrap-prefix (propertize "↳ " 'face 'nixmacs-faded))
  (visual-wrap-prefix-mode 1))

(add-hook 'prog-mode-hook #'nixmacs-code-wrap)

(defun nixmacs-detect-indent-tabs ()
  "Indent with tabs when most indented lines in the buffer already do."
  (save-excursion
    (goto-char (point-min))
    (let ((tabs 0) (spaces 0))
      (while (and (< (+ tabs spaces) 200)
                  (re-search-forward "^\\(?:\\(\t\\)\\|  \\)" nil t))
        (if (match-beginning 1) (setq tabs (1+ tabs)) (setq spaces (1+ spaces))))
      (when (> tabs spaces)
        (setq-local indent-tabs-mode t)))))

(add-hook 'prog-mode-hook #'nixmacs-detect-indent-tabs -50)
(add-hook 'conf-mode-hook #'nixmacs-detect-indent-tabs -50)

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
   '("c" . nixmacs-change)
   '("d" . nixmacs-delete)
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

(defun nixmacs-delete ()
  "Delete the selection and save it to the kill ring, as in Helix."
  (interactive)
  (if (region-active-p)
      (let ((select-enable-clipboard meow-use-clipboard))
        (kill-region (region-beginning) (region-end)))
    (meow-delete)))

(defun nixmacs-change ()
  "Change the selection and save it to the kill ring, as in Helix."
  (interactive)
  (if (region-active-p) (meow-change-save) (meow-change)))

(defun nixmacs-beacon-change ()
  "Change at every beacon cursor, as `nixmacs-change' does at one."
  (interactive)
  (if (region-active-p) (meow-beacon-change-save) (meow-beacon-change-char)))

(defun nixmacs-beacon-delete ()
  "Delete at every beacon selection, as `nixmacs-delete' does at one."
  (interactive)
  (if (region-active-p) (meow-beacon-kill-delete) (meow-beacon-noop)))

(defconst nixmacs-surround-pairs '((?\( . ?\)) (?\[ . ?\]) (?\{ . ?\}) (?< . ?>)))
(defconst nixmacs-surround-spaced '(?\( ?\[ ?\{))

(defun nixmacs-surround-pair (char)
  "Return (OPEN . CLOSE), the characters of the pair CHAR opens or closes."
  (or (assq char nixmacs-surround-pairs)
      (when-let* ((pair (rassq char nixmacs-surround-pairs)))
        (cons (car pair) (cdr pair)))
      (cons char char)))

(defun nixmacs-surround-strings (char)
  "Return (OPEN . CLOSE), the strings that wrap a selection for CHAR.
t asks for an HTML tag, f for a function name and b gives bold markup."
  (pcase char
    (?t (let* ((tag (string-trim (read-string "Tag: ")))
               (name (car (split-string tag))))
          (when (string-empty-p tag) (user-error "No tag given"))
          (cons (format "<%s>" tag) (format "</%s>" name))))
    (?f (cons (concat (read-string "Function: ") "(") ")"))
    (?b (if (derived-mode-p 'org-mode) '("*" . "*") '("**" . "**")))
    (_ (let ((pair (nixmacs-surround-pair char)))
         (if (memq char nixmacs-surround-spaced)
             (cons (string (car pair) ?\s) (string ?\s (cdr pair)))
           (cons (string (car pair)) (string (cdr pair))))))))

(defun nixmacs-surround-pair-p (open close)
  "Return non-nil when the characters OPEN and CLOSE form a pair."
  (and open close
       (equal (nixmacs-surround-pair open) (cons open close))
       (or (assq open nixmacs-surround-pairs)
           (string-match-p "[[:punct:]]" (string open)))))

(defun nixmacs-surround-matches-p (open close)
  "Return non-nil when the characters at OPEN and CLOSE pair up around balanced text.
Brackets the syntax table knows are matched with it, which skips strings and comments."
  (let ((left (char-after open))
        (right (char-after close)))
    (and (nixmacs-surround-pair-p left right)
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

(defun nixmacs-surround-bounds ()
  "Return (OPEN . CLOSE), the pair at the ends of or around the selection.
The pair may sit one space away from the selection on both sides."
  (unless (region-active-p) (user-error "Select a pair first"))
  (let ((beg (region-beginning))
        (end (region-end)))
    (cond ((and (< beg (1- end)) (nixmacs-surround-matches-p beg (1- end)))
           (cons beg (1- end)))
          ((and (> beg (point-min)) (< end (point-max))
                (nixmacs-surround-matches-p (1- beg) end))
           (cons (1- beg) end))
          ((and (> beg (1+ (point-min))) (< (1+ end) (point-max))
                (eq (char-before beg) ?\s) (eq (char-after end) ?\s)
                (nixmacs-surround-matches-p (- beg 2) (1+ end)))
           (cons (- beg 2) (1+ end)))
          (t (user-error "Selection is not inside or around a pair")))))

(defun nixmacs-surround-everywhere (function)
  "Call FUNCTION on the selection, then on every beacon selection."
  (funcall function)
  (when (bound-and-true-p meow-beacon-mode)
    (meow--beacon-apply-command (lambda () (interactive) (funcall function)))))

(defun nixmacs-surround-insert (strings)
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

(defun nixmacs-surround-replace (strings)
  "Replace the pair of the selection, and any inner spaces it has, with STRINGS.
Delete the pair when STRINGS is nil."
  (let* ((bounds (nixmacs-surround-bounds))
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

(defun nixmacs-surround-wrap (char)
  "Wrap the selection in the pair CHAR opens or closes.
An opening bracket adds inner spaces, a closing one doesn't; t, f and b
wrap in a tag, a function call or bold markup."
  (interactive (list (read-char "Wrap in: ")))
  (let ((strings (nixmacs-surround-strings char)))
    (nixmacs-surround-everywhere (lambda () (nixmacs-surround-insert strings)))))

(defun nixmacs-surround-delete ()
  "Delete the pair at the ends of or just around the selection."
  (interactive)
  (nixmacs-surround-everywhere (lambda () (nixmacs-surround-replace nil))))

(defun nixmacs-surround-change (char)
  "Replace the pair of the selection with the pair CHAR opens or closes."
  (interactive (list (read-char "Change pair to: ")))
  (let ((strings (nixmacs-surround-strings char)))
    (nixmacs-surround-everywhere (lambda () (nixmacs-surround-replace strings)))))

(use-package meow
  :demand t
  :custom
  (meow-use-clipboard t)
  (meow-cheatsheet-physical-layout meow-cheatsheet-physical-layout-ansi)
  (meow-expand-hint-remove-delay 1.5)
  (meow-keypad-describe-delay 0.4)
  :config
  (meow-setup)
  (setq meow--kbd-raise-sexp #'raise-sexp
        meow--kbd-join-sexp #'ignore)
  (dolist (entry '((ghostel-mode . insert)
                   (agent-shell-mode . insert)
                   (eshell-mode . insert)
                   (nixmacs-splash-mode . motion)
                   (dired-mode . motion)
                   (help-mode . motion)
                   (helpful-mode . motion)
                   (magit-mode . motion)
                   (org-agenda-mode . motion)
                   (eww-mode . motion)
                   (image-mode . motion)
                   (doc-view-mode . motion)))
    (add-to-list 'meow-mode-state-list entry))
  (define-key meow-beacon-state-keymap [remap nixmacs-change] #'nixmacs-beacon-change)
  (define-key meow-beacon-state-keymap [remap nixmacs-delete] #'nixmacs-beacon-delete)
  (meow-thing-register 'angle '(pair ("<") (">")) '(pair ("<") (">")))
  (add-to-list 'meow-char-thing-table '(?< . angle))
  (meow-global-mode 1)
  (add-hook 'server-after-make-frame-hook #'nixmacs-meow-faces)
  (add-hook 'enable-theme-functions #'nixmacs-meow-faces))

(defun nixmacs-meow-faces (&rest _)
  "Recompute Meow's hint colors in a graphical frame when one exists, else the current frame."
  (when-let* ((frame (or (seq-find #'display-graphic-p (frame-list))
                         (selected-frame))))
    (with-selected-frame frame (meow--prepare-face))))

(defun nixmacs-tty-cursor-sequence (buffer)
  "Return the DECSCUSR escape sequence for BUFFER's current Meow state."
  (with-current-buffer buffer
    (cond ((bound-and-true-p meow-insert-mode) "\e[6 q") ; steady bar
          ((bound-and-true-p meow-motion-mode) "\e[4 q") ; steady underline
          (t "\e[2 q"))))                                ; steady block

(defun nixmacs-tty-update-cursor (&optional frame)
  "Sync the terminal cursor shape to Meow's state on TTY FRAME."
  (let* ((frame (if (framep frame) frame (selected-frame)))
         (tty (and (frame-live-p frame) (not (display-graphic-p frame)) (frame-terminal frame))))
    (when (and tty (terminal-live-p tty))
      (let ((seq (nixmacs-tty-cursor-sequence (window-buffer (frame-selected-window frame)))))
        (unless (equal (terminal-parameter tty 'nixmacs-tty-cursor) seq)
          (set-terminal-parameter tty 'nixmacs-tty-cursor seq)
          (send-string-to-terminal seq tty))))))

(defun nixmacs-tty-reset-cursor (&optional frame)
  "Restore the terminal's default cursor shape when closing a TTY FRAME."
  (let* ((frame (if (framep frame) frame (selected-frame)))
         (tty (and (frame-live-p frame) (not (display-graphic-p frame)) (frame-terminal frame))))
    (when (and tty (terminal-live-p tty))
      (set-terminal-parameter tty 'nixmacs-tty-cursor nil)
      (send-string-to-terminal "\e[0 q" tty))))

(dolist (hook '(meow-insert-enter-hook meow-insert-exit-hook
                meow-normal-mode-hook meow-motion-mode-hook
                meow-keypad-mode-hook meow-beacon-mode-hook))
  (add-hook hook #'nixmacs-tty-update-cursor))
(add-hook 'window-selection-change-functions #'nixmacs-tty-update-cursor)
(add-hook 'window-buffer-change-functions #'nixmacs-tty-update-cursor)
(add-hook 'after-make-frame-functions #'nixmacs-tty-update-cursor)
(add-hook 'delete-frame-functions #'nixmacs-tty-reset-cursor)
(add-hook 'kill-emacs-hook #'nixmacs-tty-reset-cursor)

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
  (which-key-idle-delay 0.4)
  (which-key-sort-order 'which-key-key-order-alpha)
  (which-key-add-column-padding 2)
  (which-key-side-window-max-height 0.6)
  :config
  (add-to-list 'which-key-replacement-alist
               '((nil . "\\`meow-digit-argument\\'") . t))
  (which-key-mode 1))

(defun nixmacs-posframe-bottom-center (info)
  "Place the popup near the bottom, centered, as INFO describes.
That is 64 pixels up in a graphical frame and 2 rows up in a terminal."
  (cons (/ (- (plist-get info :parent-frame-width)
              (plist-get info :posframe-width))
           2)
        (- (plist-get info :parent-frame-height)
           (plist-get info :posframe-height)
           (if (display-graphic-p) 64 2))))

(defun nixmacs-which-key-posframe-size (_)
  "Let the key popup grow to 60% of the frame tall and 80% wide."
  (cons (round (* (frame-height) 0.6))
        (round (* (frame-width) 0.8))))

(use-package which-key-posframe
  :after which-key
  :demand t
  :custom
  (which-key-posframe-poshandler #'nixmacs-posframe-bottom-center)
  (which-key-posframe-border-width 1)
  (which-key-posframe-parameters '((left-fringe . 12) (right-fringe . 12)
                                   (alpha-background . 92)))
  :config
  (face-spec-set 'which-key-posframe
                 `((t :background ,(modus-themes-get-color-value 'bg-main)))
                 'face-override-spec)
  (face-spec-set 'which-key-posframe-border
                 `((t :background ,(modus-themes-get-color-value 'border)))
                 'face-override-spec)
  (which-key-posframe-mode 1)
  (setq which-key-custom-popup-max-dimensions-function
        #'nixmacs-which-key-posframe-size)
  (advice-add 'which-key-posframe--show-buffer :filter-return #'nixmacs-posframe-fringe))

(defun nixmacs-escape-quits-read (char)
  "Quit when CHAR, a key just read, is Esc; otherwise return CHAR."
  (if (memq char '(?\e escape)) (signal 'quit nil) char))

(advice-add 'read-char-exclusive :filter-return #'nixmacs-escape-quits-read)
(advice-add 'read-char :filter-return #'nixmacs-escape-quits-read)

(defun nixmacs-escape-quits-events (fn &rest args)
  "Call FN with ARGS, quitting when Esc is read as an event."
  (advice-add 'read-event :filter-return #'nixmacs-escape-quits-read)
  (unwind-protect (apply fn args)
    (advice-remove 'read-event #'nixmacs-escape-quits-read)))

(with-eval-after-load 'ox
  (advice-add 'org-export--dispatch-action :around #'nixmacs-escape-quits-events))

(defun nixmacs-escape-insert ()
  "Close the completion popup and return to normal state."
  (interactive)
  (when (bound-and-true-p completion-in-region-mode)
    (corfu-quit))
  (when (meow-insert-mode-p)
    (meow-insert-exit)))

(defun nixmacs-escape-normal ()
  "Cancel the selection, or close the documentation popup or the bottom popup."
  (interactive)
  (cond ((region-active-p) (meow-cancel-selection))
        ((and (fboundp 'eldoc-box-quit-frame)
              (bound-and-true-p eldoc-box--frame)
              (frame-visible-p eldoc-box--frame))
         (eldoc-box-quit-frame))
        ((nixmacs-close-popups))))

(defun nixmacs-escape-motion ()
  "Leave the tool buffer shown in this window."
  (interactive)
  (cond ((derived-mode-p 'nixmacs-splash-mode) (nixmacs-quit-dashboard))
        ((and (derived-mode-p 'dired-mode) (fboundp 'dirvish-curr) (dirvish-curr))
         (dirvish-quit))
        ((derived-mode-p 'org-agenda-mode) (org-agenda-quit))
        ((bound-and-true-p nano-agenda-mode) (nano-agenda-kill))
        ((region-active-p) (meow-cancel-selection))
        (t (quit-window))))

(keymap-set meow-insert-state-keymap "<escape>" #'nixmacs-escape-insert)
(keymap-set meow-normal-state-keymap "<escape>" #'nixmacs-escape-normal)
(keymap-set meow-motion-state-keymap "<escape>" #'nixmacs-escape-motion)

(define-key function-key-map [escape] nil)
(keymap-global-set "<escape>" #'keyboard-quit)
(dolist (map (list minibuffer-local-map read-expression-map))
  (keymap-set map "<escape>" #'abort-minibuffers))
(keymap-set isearch-mode-map "<escape>" #'isearch-cancel)

(with-eval-after-load 'embark
  (keymap-set embark-general-map "<escape>" #'abort-recursive-edit))

(with-eval-after-load 'transient
  (keymap-set transient-map "<escape>" #'transient-quit-one))
