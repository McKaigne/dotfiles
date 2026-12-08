;;; tools.el -*- lexical-binding: t -*-

(setq ghostel-module-directory nixmacs-ghostel-module-directory
      ghostel-module-auto-install nil)

(use-package ghostel
  :commands (ghostel ghostel-project ghostel-create)
  :custom
  (ghostel-keymap-exceptions
   '("C-c" "C-x" "C-u" "C-h" "M-x" "M-:" "C-\\"
     "C-." "M-SPC"))
  :config
  (keymap-set ghostel-mode-map "M-SPC" #'meow-keypad)
  (add-hook 'ghostel-exit-functions #'nixmacs-terminal-popup-exit))

(defvar-local nixmacs-terminal-popup nil)
(defvar-local nixmacs-terminal-popup-origin nil)

(defvar nixmacs-terminal-popup-action
  '((display-buffer-reuse-window display-buffer-in-side-window)
    (side . bottom) (slot . 0) (window-height . 0.3)))

(defun nixmacs-terminal-root ()
  "Return the project root, or `default-directory' outside a project."
  (if-let* ((project (project-current))) (project-root project) default-directory))

(defun nixmacs-terminal-popup-name ()
  "Return the popup terminal's buffer name for the current project."
  (format "*ghostel-popup: %s*"
          (if-let* ((project (project-current))) (project-name project) "main")))

(defun nixmacs-terminal-popup-windows ()
  "Return the windows of this frame showing a popup terminal."
  (seq-filter (lambda (window)
                (buffer-local-value 'nixmacs-terminal-popup (window-buffer window)))
              (window-list nil 'nomini)))

(defun nixmacs-terminal-enter-insert ()
  "Put the selected terminal in insert state."
  (when (and (bound-and-true-p meow-mode) (not (meow-insert-mode-p)))
    (meow--switch-state 'insert)))

(defun nixmacs-terminal-return-to (window)
  "Select WINDOW if it still exists, else any ordinary window."
  (select-window
   (if (window-live-p window)
       window
     (or (get-mru-window nil nil t) (frame-first-window)))))

(defun nixmacs-terminal-popup-close ()
  "Hide every popup terminal in this frame and return to where it was opened."
  (let (origin)
    (dolist (window (nixmacs-terminal-popup-windows))
      (setq origin (or origin (buffer-local-value 'nixmacs-terminal-popup-origin
                                                  (window-buffer window))))
      (when (window-live-p window)
        (quit-restore-window window 'bury)))
    (nixmacs-terminal-return-to origin)))

(defun nixmacs-terminal-popup-exit (buffer _event)
  "Return focus to the popup's origin when its shell in BUFFER exits."
  (when (buffer-local-value 'nixmacs-terminal-popup buffer)
    (let ((origin (buffer-local-value 'nixmacs-terminal-popup-origin buffer)))
      (run-at-time 0 nil #'nixmacs-terminal-return-to origin))))

(defun nixmacs-terminal-toggle (&optional recreate)
  "Toggle a terminal popup in the project root.
With RECREATE, start a fresh terminal in place of the old one."
  (interactive "P")
  (if (and (nixmacs-terminal-popup-windows) (not recreate))
      (nixmacs-terminal-popup-close)
    (when (nixmacs-terminal-popup-windows)
      (nixmacs-terminal-popup-close))
    (let* ((origin (selected-window))
           (name (nixmacs-terminal-popup-name))
           (buffer (get-buffer name)))
      (when (and recreate (buffer-live-p buffer))
        (let ((kill-buffer-query-functions nil))
          (kill-buffer buffer))
        (setq buffer nil))
      (unless (buffer-live-p buffer)
        (let ((default-directory (nixmacs-terminal-root)))
          (setq buffer (ghostel-create name nixmacs-terminal-popup-action)))
        (with-current-buffer buffer
          (setq nixmacs-terminal-popup t)))
      (with-current-buffer buffer
        (setq nixmacs-terminal-popup-origin origin))
      (select-window (or (get-buffer-window buffer)
                         (display-buffer buffer nixmacs-terminal-popup-action)))
      (nixmacs-terminal-enter-insert))))

(defun nixmacs-terminal-here (&optional here)
  "Open a terminal in this window, in the project root.
With HERE, open it in `default-directory' instead."
  (interactive "P")
  (if (or here (not (project-current)))
      (ghostel)
    (ghostel-project))
  (nixmacs-terminal-enter-insert))

(defun nixmacs-agent-shell-dot-subdir (subdir)
  "Keep `agent-shell' state under `nixmacs-state-directory', not inside repos."
  (nixmacs-state-file (file-name-concat "agent-shell" subdir)))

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
   (list #'agent-shell-antigravity-make-agent-config))
  (agent-shell-preferred-agent-config 'antigravity)
  (agent-shell-dot-subdir-function #'nixmacs-agent-shell-dot-subdir)
  (agent-shell-display-action '(display-buffer-reuse-window)))

(defun nixmacs-dirvish-side-select-last ()
  "Select the window used last before the sidebar."
  (when-let* ((window (get-mru-window nil nil t)))
    (select-window window)))

(use-package dirvish
  :demand t
  :custom
  (dirvish-attributes '(nerd-icons subtree-state vc-state file-size))
  (dirvish-side-width 32)
  (dirvish-mode-line-bar-image-width 0)
  (dirvish-use-mode-line nil)
  (dired-listing-switches "-l --almost-all --human-readable --group-directories-first --no-group")
  (dired-dwim-target t)
  (delete-by-moving-to-trash t)
  (dired-kill-when-opening-new-dired-buffer t)
  (dirvish-side-open-file-action #'nixmacs-dirvish-side-select-last)
  :config
  (require 'dirvish-side)
  (require 'dirvish-subtree)
  (keymap-set dirvish-mode-map "DEL" #'dired-up-directory)
  (keymap-set dirvish-mode-map "TAB" #'dirvish-subtree-toggle)
  (keymap-set dirvish-mode-map "h" #'dired-up-directory)
  (keymap-set dirvish-mode-map "l" #'dired-find-file)
  (dolist (key '("L" "o" "S-<return>"))
    (keymap-set dirvish-mode-map key #'dired-find-file-other-window))
  (dirvish-override-dired-mode 1)
  (dirvish-side-follow-mode 1))

(use-package helpful
  :commands (helpful-callable helpful-variable helpful-key helpful-command
             helpful-at-point))

(use-package eww
  :custom
  (eww-search-prefix "https://search.brave.com/search?q="))

(use-package dictionary
  :custom
  (dictionary-use-single-buffer t)
  :config
  (face-spec-set 'dictionary-word-definition-face `((t :family ,nixmacs-font))
                 'face-override-spec)
  (face-spec-set 'dictionary-word-entry-face '((t :inherit nixmacs-strong))
                 'face-override-spec)
  (face-spec-set 'dictionary-reference-face '((t :inherit link))
                 'face-override-spec)
  (face-spec-set 'dictionary-button-face '((t :inherit link :weight semibold))
                 'face-override-spec))

(defvar-local nixmacs-markdown-preview-source nil)

(defun nixmacs-markdown-render-code (dom)
  "Render DOM as inline code."
  (shr-fontize-dom dom 'org-code))

(defun nixmacs-markdown-render-code-block (dom)
  "Render DOM as a code block, keeping its whitespace."
  (let ((start (point)))
    (shr-tag-pre dom)
    (shr-add-font start (point) 'org-block)))

(defun nixmacs-markdown-preview ()
  "Render Markdown in a reading pane, or refresh its preview."
  (interactive)
  (require 'eww)
  (require 'markdown-mode)
  (let* ((source (or nixmacs-markdown-preview-source (current-buffer)))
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
              (setq-local nixmacs-markdown-preview-source source
                          default-directory directory
                          shr-use-fonts nil
                          shr-use-colors nil
                          shr-inhibit-images t
                          shr-table-horizontal-line ?─
                          shr-table-vertical-line ?│
                          shr-table-corner ?┼
                          shr-external-rendering-functions
                          '((code . nixmacs-markdown-render-code)
                            (pre . nixmacs-markdown-render-code-block))
                          eww-data (list :url url))
              (dotimes (index 6)
                (face-remap-add-relative
                 (intern (format "shr-h%d" (1+ index)))
                 :inherit (intern (format "org-level-%d" (1+ index)))
                 :height 1.0 :weight 'bold :slant 'normal))
              (let ((map (copy-keymap eww-mode-map)))
                (keymap-set map "g" #'nixmacs-markdown-preview)
                (use-local-map map)))
            (pop-to-buffer preview t)
            (with-current-buffer html
              (goto-char (point-min))
              (eww-display-html 'utf-8 url nil nil preview))
            (with-current-buffer preview (set-buffer-modified-p nil))))
      (kill-buffer html))
    (set-buffer preview)))
