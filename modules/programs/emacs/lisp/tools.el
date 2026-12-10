;;; tools.el -*- lexical-binding: t -*-

(setq ghostel-module-directory deus-ghostel-module-directory
      ghostel-module-auto-install nil)

(defvar deus--ghostel-syncing nil
  "Non-nil while syncing Ghostel input mode and Meow state.")

(defun deus-ghostel-on-insert-enter ()
  "Switch Ghostel to live terminal input and bar cursor in Meow insert state."
  (when (and (not deus--ghostel-syncing) (derived-mode-p 'ghostel-mode))
    (let ((deus--ghostel-syncing t))
      (when (fboundp 'ghostel--terminal-input-mode-p)
        (unless (ghostel--terminal-input-mode-p)
          (ghostel-semi-char-mode)))
      (when (fboundp 'meow--update-cursor)
        (meow--update-cursor)))))

(defun deus-ghostel-on-insert-exit ()
  "Switch Ghostel to read-only Emacs mode outside Meow insert state."
  (when (and (not deus--ghostel-syncing) (derived-mode-p 'ghostel-mode))
    (let ((deus--ghostel-syncing t))
      (when (fboundp 'ghostel--terminal-input-mode-p)
        (when (ghostel--terminal-input-mode-p)
          (ghostel-emacs-mode)))
      (when (fboundp 'meow--update-cursor)
        (meow--update-cursor)))))

(defun deus-ghostel-on-readonly-enter ()
  "Exit Meow insert state if Ghostel enters read-only mode externally."
  (when (and (not deus--ghostel-syncing)
             (derived-mode-p 'ghostel-mode)
             (bound-and-true-p meow-insert-mode))
    (let ((deus--ghostel-syncing t))
      (meow--switch-state 'normal))))

(defun deus-ghostel-sync-cursor (&rest _)
  "Keep Meow's state-derived cursor shape authoritative inside Ghostel."
  (when (and (derived-mode-p 'ghostel-mode)
             (bound-and-true-p meow-mode)
             (fboundp 'meow--update-cursor))
    (meow--update-cursor)))

(use-package ghostel
  :commands (ghostel ghostel-project ghostel-create)
  :custom
  (ghostel-ignore-cursor-change t)
  (ghostel-readonly-fast-exit nil)
  (ghostel-readonly-default-mode 'emacs)
  (ghostel-keymap-exceptions
   '("C-c" "C-x" "C-u" "C-h" "M-x" "M-:" "C-\\"
     "C-." "M-SPC" "M-<up>" "M-<down>" "M-<left>" "M-<right>"))
  :config
  (keymap-set ghostel-mode-map "M-SPC" #'meow-keypad)
  (add-hook 'ghostel-mode-hook
            (lambda ()
              (setq-local line-spacing 0)
              (add-hook 'meow-insert-enter-hook #'deus-ghostel-on-insert-enter nil t)
              (add-hook 'meow-insert-exit-hook #'deus-ghostel-on-insert-exit nil t)
              (when (bound-and-true-p meow-mode)
                (if (bound-and-true-p meow-insert-mode)
                    (deus-ghostel-on-insert-enter)
                  (deus-ghostel-on-insert-exit)))))
  (add-hook 'ghostel-readonly-enter-hook #'deus-ghostel-on-readonly-enter)
  (advice-add 'ghostel--enter-readonly-state :after #'deus-ghostel-sync-cursor)
  (advice-add 'ghostel--leave-readonly-state :after #'deus-ghostel-sync-cursor)
  (add-hook 'ghostel-exit-functions #'deus-terminal-popup-exit))

(defvar-local deus-terminal-popup nil)
(defvar-local deus-terminal-popup-origin nil)

(defvar deus-terminal-popup-action
  '((display-buffer-reuse-window display-buffer-in-side-window)
    (side . bottom) (slot . 0) (window-height . 0.3)))

(defun deus-terminal-root ()
  "Return the project root, or `default-directory' outside a project."
  (if-let* ((project (project-current))) (project-root project) default-directory))

(defun deus-terminal-popup-name ()
  "Return the popup terminal's buffer name for the current project."
  (format "*ghostel-popup: %s*"
          (if-let* ((project (project-current))) (project-name project) "main")))

(defun deus-terminal-popup-windows ()
  "Return the windows of this frame showing a popup terminal."
  (seq-filter (lambda (window)
                (buffer-local-value 'deus-terminal-popup (window-buffer window)))
              (window-list nil 'nomini)))

(defun deus-terminal-enter-insert ()
  "Put the selected terminal in insert state."
  (when (and (bound-and-true-p meow-mode) (not (meow-insert-mode-p)))
    (meow--switch-state 'insert)))

(defun deus-terminal-return-to (window)
  "Select WINDOW if it still exists, else any ordinary window."
  (select-window
   (if (window-live-p window)
       window
     (or (get-mru-window nil nil t) (frame-first-window)))))

(defun deus-terminal-popup-close ()
  "Hide every popup terminal in this frame and return to where it was opened."
  (let (origin)
    (dolist (window (deus-terminal-popup-windows))
      (setq origin (or origin (buffer-local-value 'deus-terminal-popup-origin
                                                  (window-buffer window))))
      (when (window-live-p window)
        (quit-restore-window window 'bury)))
    (deus-terminal-return-to origin)))

(defun deus-terminal-popup-exit (buffer _event)
  "Return focus to the popup's origin when its shell in BUFFER exits."
  (when (buffer-local-value 'deus-terminal-popup buffer)
    (let ((origin (buffer-local-value 'deus-terminal-popup-origin buffer)))
      (run-at-time 0 nil #'deus-terminal-return-to origin))))

(defun deus-terminal-toggle (&optional recreate)
  "Toggle a terminal popup in the project root.
With RECREATE, start a fresh terminal in place of the old one."
  (interactive "P")
  (if (and (deus-terminal-popup-windows) (not recreate))
      (deus-terminal-popup-close)
    (when (deus-terminal-popup-windows)
      (deus-terminal-popup-close))
    (let* ((origin (selected-window))
           (name (deus-terminal-popup-name))
           (buffer (get-buffer name)))
      (when (and recreate (buffer-live-p buffer))
        (let ((kill-buffer-query-functions nil))
          (kill-buffer buffer))
        (setq buffer nil))
      (unless (buffer-live-p buffer)
        (let ((default-directory (deus-terminal-root)))
          (setq buffer (ghostel-create name deus-terminal-popup-action)))
        (with-current-buffer buffer
          (setq deus-terminal-popup t)))
      (with-current-buffer buffer
        (setq deus-terminal-popup-origin origin))
      (select-window (or (get-buffer-window buffer)
                         (display-buffer buffer deus-terminal-popup-action)))
      (deus-terminal-enter-insert))))

(defun deus-terminal-here (&optional here)
  "Open a terminal in this window, in the project root.
With HERE, open it in `default-directory' instead."
  (interactive "P")
  (if (or here (not (project-current)))
      (ghostel)
    (ghostel-project))
  (deus-terminal-enter-insert))

(defun deus-agent-shell-dot-subdir (subdir)
  "Keep `agent-shell' state under `deus-state-directory', not inside repos."
  (deus-state-file (file-name-concat "agent-shell" subdir)))

(use-package agent-shell
  :commands (agent-shell
             agent-shell-toggle
             agent-shell-new-shell
             agent-shell-send-dwim
             agent-shell-send-region
             agent-shell-send-file
             agent-shell-prompt-compose
             agent-shell-set-session-model
             agent-shell-set-session-mode
             agent-shell-set-session-thought-level
             agent-shell-interrupt)
  :custom
  (agent-shell-antigravity-acp-command '("agy" "acp"))
  (agent-shell-antigravity-authentication '((:none . t)))
  (agent-shell-agent-configs
   (list #'agent-shell-antigravity-make-agent-config
         #'agent-shell-anthropic-make-claude-code-config
         #'agent-shell-openai-make-codex-config))
  (agent-shell-preferred-agent-config 'antigravity)
  (agent-shell-dot-subdir-function #'deus-agent-shell-dot-subdir)
  (agent-shell-display-action '(display-buffer-reuse-window)))

(use-package gptel
  :commands (gptel gptel-send gptel-menu gptel-rewrite)
  :custom
  (gptel-default-mode 'org-mode))

(defun deus-dirvish-side-select-last ()
  "Select the window used last before the sidebar."
  (when-let* ((window (get-mru-window nil nil t)))
    (select-window window)))

(defun deus-dirvish-reset-hscroll (&rest _)
  "Keep Dirvish windows anchored at column 0 so icons and names stay visible."
  (when (derived-mode-p 'dired-mode)
    (setq-local auto-hscroll-mode nil
                truncate-lines t)
    (dolist (win (get-buffer-window-list (current-buffer) nil t))
      (when (> (window-hscroll win) 0)
        (set-window-hscroll win 0)))))

(use-package dirvish
  :defer 0.3
  :commands (dirvish dirvish-side dirvish-dwim dirvish-quick-access
             dirvish-fd dirvish-dispatch dired dired-jump)
  :custom
  (dirvish-attributes '(vc-state subtree-state catppuccin-icons collapse file-time file-size))
  (dirvish-side-attributes '(vc-state subtree-state catppuccin-icons collapse file-size))
  (dirvish-side-width 38)
  (dirvish-window-fringe 6)
  (dirvish-subtree-state-style 'nerd)
  (dirvish-mode-line-bar-image-width nil)
  (dirvish-use-header-line t)
  (dirvish-use-mode-line nil)
  (dirvish-header-line-height '(24 . 28))
  (dirvish-side-header-line-format '(:left (project) :right (vc-info omit index)))
  (dirvish-header-line-format '(:left (path) :right (sort omit vc-info free-space index)))
  (dirvish-default-layout '(1 0.14 0.55))
  (dirvish-yank-new-name-style 'append-to-filename)
  (dirvish-quick-access-entries
   '(("h" "~/" "Home")
     ("d" "~/Downloads/" "Downloads")
     ("p" "~/Projects/" "Projects")
     ("n" "/etc/nixos/" "NixOS")
     ("o" "~/Areas/Org/" "Org")
     ("D" "~/Documents/" "Documents")
     ("t" "/tmp/" "Temp")))
  (dired-listing-switches "-l --almost-all --human-readable --group-directories-first --no-group")
  (dired-dwim-target t)
  (dired-recursive-copies 'always)
  (dired-recursive-deletes 'top)
  (dired-create-destination-dirs 'ask)
  (dired-auto-revert-buffer t)
  (dired-mouse-drag-files t)
  (mouse-drag-and-drop-region-cross-program t)
  (wdired-allow-to-change-permissions t)
  (dired-omit-files "\\`[.]?#\\|\\`[.][.]?\\'\\|\\`\\.\\(?:git\\|DS_Store\\|stversions\\)\\'\\|\\`__pycache__\\'")
  (delete-by-moving-to-trash t)
  (dired-kill-when-opening-new-dired-buffer t)
  (dirvish-side-open-file-action #'deus-dirvish-side-select-last)
  :config
  (dolist (lib '(dirvish-side dirvish-subtree dirvish-collapse dirvish-vc
                 dirvish-widgets dirvish-icons dirvish-yank dirvish-quick-access
                 dirvish-fd dirvish-narrow dirvish-history dirvish-ls
                 dirvish-peek dirvish-emerge dirvish-extras dired-x wdired))
    (require lib))
  (dirvish-define-attribute catppuccin-icons
    "File and folder icons from the Catppuccin Mocha SVG icon pack."
    :width (+ (length dirvish-icon-delimiter) 2)
    (let* ((is-dir (eq (car f-type) 'dir))
           (expanded (and is-dir (fboundp 'dirvish-subtree--expanded-p)
                          (dirvish-subtree--expanded-p)))
           (icon (if (display-graphic-p)
                     (if is-dir
                         (deus-svg-icon-for-dir f-str expanded 18 hl-face)
                       (deus-svg-icon-for-file f-str 18 hl-face))
                   (let ((icon-attrs (when hl-face `(:face ,hl-face))))
                     (if is-dir
                         (apply #'nerd-icons-icon-for-dir f-name icon-attrs)
                       (apply #'nerd-icons-icon-for-file f-str icon-attrs)))))
           (icon-str (concat icon (propertize dirvish-icon-delimiter 'face hl-face)))
           (ov (make-overlay (1- f-beg) f-beg)))
      (overlay-put ov 'after-string icon-str)
      `(ov . ,ov)))
  (define-fringe-bitmap 'dirvish-vc-gutter [7] nil 3 '(center repeated))
  (keymap-set dirvish-mode-map "DEL" #'dired-up-directory)
  (keymap-set dirvish-mode-map "TAB" #'dirvish-subtree-toggle)
  (keymap-set dirvish-mode-map "<backtab>" #'dirvish-subtree-remove)
  (keymap-set dirvish-mode-map "h" #'dired-up-directory)
  (keymap-set dirvish-mode-map "l" #'dired-find-file)
  (dolist (key '("L" "o" "S-<return>"))
    (keymap-set dirvish-mode-map key #'dired-find-file-other-window))
  (keymap-set dirvish-mode-map "?" #'dirvish-dispatch)
  (keymap-set dirvish-mode-map "a" #'dirvish-quick-access)
  (keymap-set dirvish-mode-map "f" #'dirvish-layout-toggle)
  (keymap-set dirvish-mode-map "i" #'dirvish-file-info-menu)
  (keymap-set dirvish-mode-map "y" #'dirvish-yank-menu)
  (keymap-set dirvish-mode-map "W" #'wdired-change-to-wdired-mode)
  (keymap-set dirvish-mode-map "N" #'dirvish-narrow)
  (keymap-set dirvish-mode-map "F" #'dirvish-fd)
  (keymap-set dirvish-mode-map "s" #'dirvish-quicksort)
  (keymap-set dirvish-mode-map "S" #'dirvish-ls-switches-menu)
  (keymap-set dirvish-mode-map "H" #'dirvish-history-jump)
  (keymap-set dirvish-mode-map "M-p" #'dirvish-history-go-backward)
  (keymap-set dirvish-mode-map "M-n" #'dirvish-history-go-forward)
  (keymap-set dirvish-mode-map "M" #'dirvish-mark-menu)
  (keymap-set dirvish-mode-map "v" #'dirvish-vc-menu)
  (keymap-set dirvish-mode-map "E" #'dirvish-emerge-menu)
  (keymap-set dirvish-mode-map "." #'dired-omit-mode)
  (keymap-set dirvish-mode-map "M-t" #'dirvish-setup-menu)
  (dolist (hook '(dirvish-mode-hook
                  dirvish-setup-hook
                  dirvish-find-entry-hook
                  dired-after-readin-hook))
    (add-hook hook #'deus-dirvish-reset-hscroll))
  (dirvish-override-dired-mode 1)
  (dirvish-side-follow-mode 1)
  (dirvish-peek-mode 1))

(defvar deus-dirvish-follow-timer nil)

(defun deus-dirvish-safe-auto-jump (orig-fn &rest args)
  "Debounce `dirvish-side--auto-jump' and protect it during project switches."
  (when (and (not (minibufferp))
             (not (active-minibuffer-window))
             (not (bound-and-true-p consult--preview-function))
             buffer-file-name
             (not (file-remote-p buffer-file-name))
             (file-exists-p buffer-file-name))
    (when (timerp deus-dirvish-follow-timer)
      (cancel-timer deus-dirvish-follow-timer))
    (let ((buf (current-buffer)))
      (setq deus-dirvish-follow-timer
            (run-with-idle-timer
             0.15 nil
             (lambda ()
               (setq deus-dirvish-follow-timer nil)
               (when (and (buffer-live-p buf)
                          (eq buf (window-buffer (selected-window)))
                          (not (active-minibuffer-window)))
                 (with-current-buffer buf
                   (let ((dired-kill-when-opening-new-dired-buffer nil))
                     (ignore-errors (apply orig-fn args)))
                   (dolist (win (window-list nil 'nomini))
                     (with-current-buffer (window-buffer win)
                       (deus-dirvish-reset-hscroll)))))))))))

(advice-add 'dirvish-side--auto-jump :around #'deus-dirvish-safe-auto-jump)

(use-package helpful
  :commands (helpful-callable helpful-variable helpful-key helpful-command
             helpful-at-point))

(use-package eww
  :commands (eww eww-open-file eww-search-words eww-mode)
  :custom
  (eww-search-prefix "https://search.brave.com/search?q="))

(use-package dictionary
  :commands (dictionary-search dictionary-lookup-definition dictionary)
  :custom
  (dictionary-use-single-buffer t)
  :config
  (face-spec-set 'dictionary-word-definition-face `((t :family ,deus-font))
                 'face-override-spec)
  (face-spec-set 'dictionary-word-entry-face '((t :inherit deus-strong))
                 'face-override-spec)
  (face-spec-set 'dictionary-reference-face '((t :inherit link))
                 'face-override-spec)
  (face-spec-set 'dictionary-button-face '((t :inherit link :weight semibold))
                 'face-override-spec))

(defvar-local deus-markdown-preview-source nil)

(defun deus-markdown-render-code (dom)
  "Render DOM as inline code."
  (shr-fontize-dom dom 'org-code))

(defun deus-markdown-render-code-block (dom)
  "Render DOM as a code block, keeping its whitespace."
  (let ((start (point)))
    (shr-tag-pre dom)
    (shr-add-font start (point) 'org-block)))

(defun deus-markdown-preview ()
  "Render Markdown in a reading pane, or refresh its preview."
  (interactive)
  (require 'eww)
  (require 'markdown-mode)
  (let* ((source (or deus-markdown-preview-source (current-buffer)))
         (html (generate-new-buffer " *Markdown HTML*"))
         preview)
    (unwind-protect
        (with-current-buffer source
          (unless (derived-mode-p 'markdown-mode 'markdown-ts-mode)
            (user-error "Open a Markdown buffer first"))
          (let* ((name (buffer-name))
                 (directory default-directory)
                 (url (url-encode-url (concat "file://" (or buffer-file-name directory))))
                 (text (save-restriction (widen) (buffer-string))))
            (with-temp-buffer
              (insert text)
              (delay-mode-hooks (markdown-mode))
              (let ((mark-active nil))
                (markdown-standalone (buffer-name html) name)))
            (setq preview (get-buffer-create (format "*Markdown: %s*" name)))
            (with-current-buffer preview
              (eww-mode)
              (setq-local deus-markdown-preview-source source
                          default-directory directory
                          shr-use-fonts nil
                          shr-use-colors nil
                          shr-inhibit-images t
                          shr-table-horizontal-line ?─
                          shr-table-vertical-line ?│
                          shr-table-corner ?┼
                          shr-external-rendering-functions
                          '((code . deus-markdown-render-code)
                            (pre . deus-markdown-render-code-block))
                          eww-data (list :url url))
              (dotimes (index 6)
                (face-remap-add-relative
                 (intern (format "shr-h%d" (1+ index)))
                 :inherit (intern (format "org-level-%d" (1+ index)))
                 :height 1.0 :weight 'bold :slant 'normal))
              (let ((map (copy-keymap eww-mode-map)))
                (keymap-set map "g" #'deus-markdown-preview)
                (use-local-map map)))
            (pop-to-buffer preview t)
            (with-current-buffer html
              (goto-char (point-min))
              (eww-display-html 'utf-8 url nil nil preview))
            (with-current-buffer preview (set-buffer-modified-p nil))))
      (kill-buffer html))
    (set-buffer preview)))
