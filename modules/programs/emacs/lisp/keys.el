;;; keys.el -*- lexical-binding: t -*-

(defun nixmacs-define-keys (map &rest bindings)
  "Bind BINDINGS in MAP; each is (KEY LABEL DEFINITION)."
  (dolist (binding bindings map)
    (pcase-let ((`(,key ,label ,definition) binding))
      (when (and (symbolp definition) (not (fboundp definition))
                 (boundp definition) (keymapp (symbol-value definition)))
        (setq definition (symbol-value definition)))
      (define-key map (kbd key) (cons label definition)))))

(defmacro nixmacs-define-menu (name &rest bindings)
  "Define NAME as a keymap holding BINDINGS, each (KEY LABEL DEFINITION)."
  `(progn
     (defvar ,name (make-sparse-keymap))
     (nixmacs-define-keys ,name ,@(mapcar (lambda (b) `'(,@b)) bindings))))

(defun nixmacs-code-actions (beg &optional end)
  "Pick a code action from a list, even when only one applies."
  (interactive (eglot--code-action-bounds))
  (eglot-server-capable-or-lose :codeActionProvider)
  (eglot--read-execute-code-action (eglot-code-actions beg end)
                                   (eglot--current-server-or-lose)))

(defun nixmacs-doc-at-point ()
  "Show documentation at point in a floating box (GUI) or the bottom popup (TTY)."
  (interactive)
  (if (display-graphic-p)
      (call-interactively #'eldoc-box-help-at-point)
    (call-interactively #'eldoc-doc-buffer)))

(defun nixmacs-lsp-start ()
  "Start a language server for this buffer, or reconnect the running one."
  (interactive)
  (if (eglot-current-server)
      (call-interactively #'eglot-reconnect)
    (call-interactively #'eglot)))

(defun nixmacs-error-at-point ()
  "Show the full text of the errors at point."
  (interactive)
  (if-let* ((diagnostics (flymake-diagnostics (point))))
      (message "%s" (mapconcat #'flymake-diagnostic-text diagnostics "\n"))
    (message "No error at point")))

(defun nixmacs-search-project-symbol ()
  "Search the project for the symbol at point."
  (interactive)
  (consult-ripgrep nil (thing-at-point 'symbol t)))

(defun nixmacs-search-directory ()
  "Search the current directory."
  (interactive)
  (consult-ripgrep default-directory))

(defun nixmacs-search-other-directory ()
  "Search a directory chosen from a prompt."
  (interactive)
  (consult-ripgrep (read-directory-name "Search directory: ")))

(defun nixmacs-search-config ()
  "Search this Emacs config's source."
  (interactive)
  (consult-ripgrep nixmacs-config-source))

(defun nixmacs-search-other-project ()
  "Search a project chosen from a prompt."
  (interactive)
  (consult-ripgrep (project-prompt-project-dir)))

(defun nixmacs-search-buffer-symbol ()
  "Search this buffer for the symbol at point."
  (interactive)
  (consult-line (thing-at-point 'symbol t)))

(defun nixmacs-toggle-narrow ()
  "Widen a narrowed buffer, or narrow to the region or the defun."
  (interactive)
  (cond ((buffer-narrowed-p) (widen))
        ((region-active-p) (narrow-to-region (region-beginning) (region-end)))
        (t (narrow-to-defun))))

(defun nixmacs-kill-all-buffers ()
  "Kill every buffer and show the splash."
  (interactive)
  (when (yes-or-no-p "Kill all buffers? ")
    (save-some-buffers)
    (dolist (buffer (buffer-list))
      (unless (string-prefix-p " " (buffer-name buffer))
        (kill-buffer buffer)))
    (nixmacs-open-dashboard)))

(defun nixmacs-kill-other-buffers ()
  "Kill every buffer except this one."
  (interactive)
  (when (yes-or-no-p "Kill all other buffers? ")
    (dolist (buffer (buffer-list))
      (unless (or (eq buffer (current-buffer))
                  (string-prefix-p " " (buffer-name buffer)))
        (kill-buffer buffer)))))

(defun nixmacs-new-buffer ()
  "Open a new empty buffer."
  (interactive)
  (switch-to-buffer (generate-new-buffer "untitled")))

(defun nixmacs-save-all-buffers ()
  "Save every modified file buffer."
  (interactive)
  (save-some-buffers t))

(defun nixmacs-copy-buffer ()
  "Copy the whole buffer."
  (interactive)
  (kill-new (buffer-substring-no-properties (point-min) (point-max)))
  (message "Copied the buffer"))

(defun nixmacs-sudo-file-name (file)
  "Return FILE opened through sudo."
  (concat "/sudo::" (expand-file-name file)))

(defun nixmacs-sudo-find-file (file)
  "Open FILE as root."
  (interactive "FSudo find file: ")
  (find-file (nixmacs-sudo-file-name file)))

(defun nixmacs-sudo-this-file ()
  "Open this buffer's file again as root."
  (interactive)
  (unless buffer-file-name (user-error "This buffer isn't visiting a file"))
  (find-alternate-file (nixmacs-sudo-file-name buffer-file-name)))

(defun nixmacs-copy-this-file (new)
  "Copy this buffer's file to NEW and open the copy."
  (interactive (list (read-file-name "Copy to: ")))
  (unless buffer-file-name (user-error "This buffer isn't visiting a file"))
  (copy-file buffer-file-name new 1)
  (find-file new))

(defun nixmacs-delete-this-file ()
  "Delete this buffer's file and kill the buffer."
  (interactive)
  (let ((file (or buffer-file-name (user-error "This buffer isn't visiting a file"))))
    (when (yes-or-no-p (format "Delete %s? " (abbreviate-file-name file)))
      (delete-file file t)
      (kill-buffer))))

(defun nixmacs-find-in-emacs-directory ()
  "Find a file in the deployed Emacs directory."
  (interactive)
  (consult-fd user-emacs-directory))

(defun nixmacs-browse-emacs-directory ()
  "Browse the deployed Emacs directory."
  (interactive)
  (dired user-emacs-directory))

(defun nixmacs-find-in-config ()
  "Find a file in this Emacs config's source."
  (interactive)
  (consult-fd nixmacs-config-source))

(defun nixmacs-browse-config ()
  "Browse this Emacs config's source."
  (interactive)
  (dired nixmacs-config-source))

(defun nixmacs-find-file-here ()
  "Find a file under the current directory."
  (interactive)
  (consult-fd default-directory))

(defun nixmacs-copy-file-path ()
  "Copy this buffer's file path."
  (interactive)
  (let ((path (or buffer-file-name default-directory)))
    (kill-new (abbreviate-file-name path))
    (message "Copied %s" (abbreviate-file-name path))))

(defun nixmacs-copy-project-file-path ()
  "Copy this buffer's file path relative to the project."
  (interactive)
  (let* ((path (or buffer-file-name default-directory))
         (project (project-current))
         (relative (if project (file-relative-name path (project-root project)) path)))
    (kill-new relative)
    (message "Copied %s" relative)))

(defun nixmacs-insert-file-name ()
  "Insert this buffer's file name."
  (interactive)
  (insert (file-name-nondirectory (or buffer-file-name (buffer-name)))))

(defun nixmacs-insert-file-path ()
  "Insert this buffer's full file path."
  (interactive)
  (insert (abbreviate-file-name (or buffer-file-name default-directory))))

(defun nixmacs-insert-shell-output (command)
  "Insert the output of the shell COMMAND."
  (interactive (list (read-shell-command "Insert output of: ")))
  (insert (string-trim-right (shell-command-to-string command))))

(defun nixmacs-eval-buffer-or-region ()
  "Evaluate the region, or the whole buffer, as Emacs Lisp."
  (interactive)
  (if (region-active-p)
      (eval-region (region-beginning) (region-end))
    (eval-buffer))
  (message "Evaluated"))

(defun nixmacs-project-edit-dir-locals ()
  "Open the project's .dir-locals.el."
  (interactive)
  (find-file (expand-file-name ".dir-locals.el" (project-root (project-current t)))))

(defun nixmacs-project-find-file-other ()
  "Find a file in a project chosen from a prompt."
  (interactive)
  (let ((default-directory (project-prompt-project-dir)))
    (call-interactively #'project-find-file)))

(defun nixmacs-project-save-buffers ()
  "Save every modified buffer in the current project."
  (interactive)
  (let ((root (project-root (project-current t))))
    (save-some-buffers t (lambda ()
                           (and buffer-file-name
                                (file-in-directory-p buffer-file-name root))))))

(defun nixmacs-restart-daemon ()
  "Save, then restart the Emacs daemon through systemd."
  (interactive)
  (save-some-buffers)
  (when (yes-or-no-p "Restart the Nixmacs daemon? Every frame closes. ")
    (call-process "systemctl" nil 0 nil "--user" "restart" "emacs.service")))

(defun nixmacs-quit-without-saving ()
  "Stop Emacs without saving, after asking."
  (interactive)
  (when (yes-or-no-p "Quit Nixmacs without saving? ")
    (kill-emacs 1)))

(defun nixmacs-window-previous ()
  "Select the previous window."
  (interactive)
  (other-window -1))

(defun nixmacs-window-last-used ()
  "Select the window used before this one."
  (interactive)
  (if-let* ((window (get-mru-window nil t t)))
      (select-window window)
    (user-error "No other window")))

(defun nixmacs-window-quit ()
  "Close this window, or the frame when it is the last ordinary one."
  (interactive)
  (if (or (one-window-p) (eq (selected-window) (window-main-window)))
      (delete-frame)
    (delete-window)))

(defvar-keymap nixmacs-zoom-repeat-map
  :repeat t
  "+" #'text-scale-increase
  "=" #'text-scale-increase
  "-" #'text-scale-decrease)

(nixmacs-define-menu nixmacs-buffer-map
  ("-" "toggle narrowing" nixmacs-toggle-narrow)
  ("b" "switch buffer" consult-buffer)
  ("d" "kill buffer" nixmacs-kill-buffer)
  ("i" "ibuffer" ibuffer)
  ("K" "kill all buffers" nixmacs-kill-all-buffers)
  ("l" "last buffer" meow-last-buffer)
  ("m" "set bookmark" bookmark-set)
  ("M" "delete bookmark" bookmark-delete)
  ("n" "next buffer" next-buffer)
  ("N" "new empty buffer" nixmacs-new-buffer)
  ("O" "kill other buffers" nixmacs-kill-other-buffers)
  ("p" "previous buffer" previous-buffer)
  ("r" "revert buffer" revert-buffer)
  ("R" "rename buffer" rename-buffer)
  ("S" "save all buffers" nixmacs-save-all-buffers)
  ("x" "scratch buffer" scratch-buffer)
  ("y" "copy buffer" nixmacs-copy-buffer))

(nixmacs-define-menu nixmacs-errors-map
  ("e" "error at point" nixmacs-error-at-point)
  ("l" "buffer errors" flymake-show-buffer-diagnostics)
  ("L" "project errors" flymake-show-project-diagnostics)
  ("n" "next error" flymake-goto-next-error)
  ("p" "previous error" flymake-goto-prev-error))

(nixmacs-define-menu nixmacs-file-map
  ("c" "open project editorconfig" editorconfig-find-current-editorconfig)
  ("C" "copy this file" nixmacs-copy-this-file)
  ("d" "find directory" dired)
  ("D" "delete this file" nixmacs-delete-this-file)
  ("e" "find file in emacs.d" nixmacs-find-in-emacs-directory)
  ("E" "browse emacs.d" nixmacs-browse-emacs-directory)
  ("f" "find file" find-file)
  ("F" "find file from here" nixmacs-find-file-here)
  ("j" "jump to directory" consult-dir)
  ("l" "locate file" consult-locate)
  ("p" "find file in config" nixmacs-find-in-config)
  ("P" "browse config" nixmacs-browse-config)
  ("r" "recent files" consult-recent-file)
  ("R" "rename/move file" rename-visited-file)
  ("s" "save file" save-buffer)
  ("S" "save file as" write-file)
  ("u" "sudo find file" nixmacs-sudo-find-file)
  ("U" "sudo this file" nixmacs-sudo-this-file)
  ("y" "copy file path" nixmacs-copy-file-path)
  ("Y" "copy project file path" nixmacs-copy-project-file-path))

(nixmacs-define-menu nixmacs-insert-map
  ("e" "emoji" emoji-search)
  ("f" "file name" nixmacs-insert-file-name)
  ("F" "file path" nixmacs-insert-file-path)
  ("p" "shell command output" nixmacs-insert-shell-output)
  ("r" "from register" consult-register)
  ("s" "snippet" yas-insert-snippet)
  ("u" "unicode" insert-char)
  ("y" "from kill ring" consult-yank-pop))

(nixmacs-define-menu nixmacs-macro-map
  ("s" "start macro" kmacro-start-macro)
  ("e" "stop macro" meow-end-kmacro)
  ("r" "run macro" kmacro-call-macro)
  ("n" "name macro" kmacro-name-last-macro))

(nixmacs-define-menu nixmacs-code-map
  ("a" "code actions" nixmacs-code-actions)
  ("b" "go back" xref-go-back)
  ("c" "compile" compile)
  ("C" "recompile" recompile)
  ("d" "find definition" xref-find-definitions)
  ("D" "find references" xref-find-references)
  ("e" "evaluate buffer/region" nixmacs-eval-buffer-or-region)
  ("f" "format buffer" apheleia-format-buffer)
  ("i" "find implementations" eglot-find-implementation)
  ("j" "find workspace symbol" xref-find-apropos)
  ("k" "documentation at point" nixmacs-doc-at-point)
  ("l" "start or restart LSP" nixmacs-lsp-start)
  ("o" "organize imports" eglot-code-action-organize-imports)
  ("r" "rename" eglot-rename)
  ("t" "find type definition" eglot-find-typeDefinition)
  ("w" "delete trailing whitespace" delete-trailing-whitespace)
  ("x" "debug" dape))

(nixmacs-define-menu nixmacs-prose-map
  ("k" "all prose checks" nixmacs-prose-check-mode)
  ("c" "clichés" nixmacs-prose-toggle-cliche)
  ("f" "filler words" nixmacs-prose-toggle-filler)
  ("i" "lexical illusions" nixmacs-prose-toggle-doubled)
  ("l" "loose pronouns" nixmacs-prose-toggle-vague)
  ("m" "commonly misused" nixmacs-prose-toggle-confused)
  ("p" "passive voice" nixmacs-prose-toggle-passive)
  ("r" "repetition radar" nixmacs-prose-toggle-repeat)
  ("s" "sentence rhythm" nixmacs-prose-toggle-rhythm))

(nixmacs-define-menu nixmacs-novel-map
  ("a" "add chapter" binder-add-file)
  ("b" "chapter sidebar" binder-toggle-sidebar)
  ("c" "compile and export" nixmacs-novel-compile)
  ("d" "semibold dialogue" nixmacs-dialogue-mode)
  ("f" "focus one word class" nixmacs-word-colors-focus)
  ("g" "session word goal" nixmacs-writing-goal)
  ("i" "chapter notes" binder-toggle-notes)
  ("k" "prose checks" nixmacs-prose-map)
  ("n" "next chapter" binder-next)
  ("o" "pronoun colors" nixmacs-word-colors-pronouns)
  ("p" "previous chapter" binder-previous)
  ("s" "word colors" nixmacs-word-colors-mode)
  ("w" "writing mode" nixmacs-writing-mode))

(nixmacs-define-menu nixmacs-notes-map
  ("a" "agenda" nixmacs-agenda)
  ("c" "calendar" nano-agenda)
  ("d" "today's daily note" org-roam-dailies-goto-today)
  ("D" "daily note for a date" org-roam-dailies-goto-date)
  ("f" "find or create note" org-roam-node-find)
  ("g" "note graph" org-roam-ui-open)
  ("i" "insert note link" org-roam-node-insert)
  ("l" "backlinks" org-roam-buffer-toggle)
  ("n" "capture to inbox" nixmacs-capture)
  ("p" "process inbox item" nixmacs-process-item)
  ("r" "weekly review" nixmacs-weekly-review)
  ("s" "search notes" nixmacs-notes-search)
  ("w" "writing" nixmacs-novel-map))

(nixmacs-define-menu nixmacs-agent-map
  ("a" "antigravity" agent-shell)
  ("A" "new antigravity shell" agent-shell-new-shell)
  ("c" "compose prompt" agent-shell-prompt-compose)
  ("d" "send context" agent-shell-send-dwim)
  ("f" "send file" agent-shell-send-file)
  ("k" "interrupt" agent-shell-interrupt)
  ("m" "switch model" agent-shell-set-session-model)
  ("M" "switch mode" agent-shell-set-session-mode)
  ("r" "send region" agent-shell-send-region)
  ("t" "toggle agent shell" agent-shell-toggle)
  ("T" "thinking level" agent-shell-set-session-thought-level))

(nixmacs-define-menu nixmacs-open-map
  ("-" "directory of this file" dired-jump)
  ("a" "agenda" nixmacs-agenda)
  ("b" "default browser" browse-url-of-file)
  ("c" "calendar" nano-agenda)
  ("f" "new frame" make-frame)
  ("F" "select frame" select-frame-by-name)
  ("m" "markdown preview" nixmacs-markdown-preview)
  ("p" "project sidebar" dirvish-side)
  ("t" "toggle terminal popup" nixmacs-terminal-toggle)
  ("T" "terminal here" nixmacs-terminal-here))

(nixmacs-define-menu nixmacs-project-map
  ("." "browse project" project-find-dir)
  ("!" "run command in root" project-shell-command)
  ("&" "async command in root" project-async-shell-command)
  ("b" "switch project buffer" consult-project-buffer)
  ("c" "compile project" nixmacs-project-compile)
  ("C" "recompile project" project-recompile)
  ("d" "forget project" project-forget-project)
  ("D" "discover projects" project-remember-projects-under)
  ("e" "edit .dir-locals" nixmacs-project-edit-dir-locals)
  ("f" "find file in project" project-find-file)
  ("F" "find file in other project" nixmacs-project-find-file-other)
  ("k" "kill project buffers" project-kill-buffers)
  ("n" "set up nix shell" nixmacs-project-environment-setup)
  ("o" "find sibling file" find-sibling-file)
  ("p" "switch project" project-switch-project)
  ("s" "save project buffers" nixmacs-project-save-buffers))

(nixmacs-define-menu nixmacs-quit-map
  ("d" "restart daemon" nixmacs-restart-daemon)
  ("f" "delete frame" delete-frame)
  ("K" "kill nixmacs" save-buffers-kill-emacs)
  ("l" "restore session" desktop-read)
  ("L" "restore session from" desktop-change-dir)
  ("q" "quit nixmacs" save-buffers-kill-terminal)
  ("Q" "quit without saving" nixmacs-quit-without-saving)
  ("r" "restart nixmacs" restart-emacs)
  ("s" "save session" desktop-save-in-desktop-dir)
  ("S" "save session to" desktop-save))

(nixmacs-define-menu nixmacs-search-map
  ("B" "search open buffers" consult-line-multi)
  ("d" "search directory" nixmacs-search-directory)
  ("D" "search other directory" nixmacs-search-other-directory)
  ("e" "search config" nixmacs-search-config)
  ("i" "jump to symbol" consult-imenu)
  ("I" "jump to symbol in buffers" consult-imenu-multi)
  ("j" "jump list" consult-global-mark)
  ("k" "look up docs" devdocs-lookup)
  ("K" "install docs" devdocs-install)
  ("m" "jump to bookmark" consult-bookmark)
  ("o" "look up online" eww-search-words)
  ("p" "search project" consult-ripgrep)
  ("P" "search other project" nixmacs-search-other-project)
  ("r" "jump to mark" consult-mark)
  ("s" "search buffer" consult-line)
  ("S" "search buffer for symbol" nixmacs-search-buffer-symbol)
  ("t" "dictionary" dictionary-lookup-definition))

(nixmacs-define-menu nixmacs-toggle-map
  ("+" "zoom in" text-scale-increase)
  ("-" "zoom out" text-scale-decrease)
  ("b" "big text" global-text-scale-adjust)
  ("c" "fill column indicator" global-display-fill-column-indicator-mode)
  ("d" "git gutter" diff-hl-mode)
  ("f" "flymake" flymake-mode)
  ("F" "fullscreen" toggle-frame-fullscreen)
  ("g" "pulse on jumps" pulsar-global-mode)
  ("i" "indent guides" indent-bars-mode)
  ("I" "indent with tabs" indent-tabs-mode)
  ("l" "line numbers" display-line-numbers-mode)
  ("o" "error overlays" flyover-mode)
  ("p" "org property drawers" org-tidy-mode)
  ("r" "read-only" read-only-mode)
  ("s" "spell checker" jinx-mode)
  ("v" "visible mode" visible-mode)
  ("w" "soft line wrapping" visual-line-mode)
  ("z" "zen mode" olivetti-mode))

(nixmacs-define-menu nixmacs-git-find-map
  ("c" "find commit" magit-show-commit)
  ("f" "find file" magit-find-file)
  ("g" "find gitconfig" magit-find-git-config-file))

(nixmacs-define-menu nixmacs-git-list-map
  ("r" "list repositories" magit-list-repositories)
  ("s" "list submodules" magit-list-submodules))

(nixmacs-define-menu nixmacs-git-create-map
  ("b" "branch" magit-branch-and-checkout)
  ("c" "commit" magit-commit-create)
  ("f" "fixup" magit-commit-fixup)
  ("r" "initialize repo" magit-init)
  ("R" "clone repo" magit-clone))

(nixmacs-define-menu nixmacs-git-map
  ("." "magit file dispatch" magit-file-dispatch)
  ("/" "magit dispatch" magit-dispatch)
  ("[" "previous hunk" diff-hl-previous-hunk)
  ("]" "next hunk" diff-hl-next-hunk)
  ("b" "switch branch" magit-branch-checkout)
  ("B" "blame" magit-blame-addition)
  ("c" "create" nixmacs-git-create-map)
  ("D" "delete file" magit-file-delete)
  ("f" "find" nixmacs-git-find-map)
  ("F" "fetch" magit-fetch)
  ("g" "status" magit-status)
  ("G" "status here" magit-status-here)
  ("l" "list" nixmacs-git-list-map)
  ("d" "diff this file" magit-diff-buffer-file)
  ("L" "file log" magit-log-buffer-file)
  ("p" "push" magit-push)
  ("r" "revert hunk" diff-hl-revert-hunk)
  ("R" "revert file" vc-revert)
  ("s" "stage hunk" diff-hl-stage-current-hunk)
  ("S" "stage file" magit-file-stage)
  ("t" "list todos" magit-todos-list)
  ("U" "unstage file" magit-file-unstage))

(nixmacs-define-menu nixmacs-window-map
  ("=" "balance windows" balance-windows)
  ("d" "close window" delete-window)
  ("h" "window left" windmove-left)
  ("H" "swap with window left" windmove-swap-states-left)
  ("j" "window below" windmove-down)
  ("J" "swap with window below" windmove-swap-states-down)
  ("k" "window above" windmove-up)
  ("K" "swap with window above" windmove-swap-states-up)
  ("l" "window right" windmove-right)
  ("L" "swap with window right" windmove-swap-states-right)
  ("o" "close other windows" delete-other-windows)
  ("p" "last window" nixmacs-window-last-used)
  ("q" "quit window" nixmacs-window-quit)
  ("s" "split below" split-window-below)
  ("T" "tear off window" tear-off-window)
  ("u" "undo layout" winner-undo)
  ("U" "redo layout" winner-redo)
  ("v" "split right" split-window-right)
  ("w" "ace window" ace-window)
  ("W" "previous window" nixmacs-window-previous))

(nixmacs-define-menu nixmacs-surround-map
  ("s" "wrap selection" nixmacs-surround-wrap)
  ("d" "delete pair" nixmacs-surround-delete)
  ("c" "change pair" nixmacs-surround-change))

(nixmacs-define-keys meow-normal-state-keymap
  '("S" "surround" nixmacs-surround-map)
  '("M-j" "move down" move-text-down)
  '("M-k" "move up" move-text-up))

(nixmacs-define-keys help-map
  '("." "documentation at point" nixmacs-doc-at-point)
  '("C-f" "describe function" helpful-callable))

(nixmacs-define-menu nixmacs-fold-map
  ("z" "toggle fold" treesit-fold-toggle)
  ("o" "open all folds" treesit-fold-open-all)
  ("c" "close all folds" treesit-fold-close-all))

(nixmacs-define-keys
 mode-specific-map
 '("SPC" "find file in project" project-find-file)
 '("/" "search project" consult-ripgrep)
 '("," "switch buffer" consult-buffer)
 '("." "find file" find-file)
 '("*" "search project for symbol" nixmacs-search-project-symbol)
 '("`" "last buffer" meow-last-buffer)
 '("'" "resume last search" vertico-repeat)
 '(";" "eval expression" pp-eval-expression)
 '(":" "M-x" execute-extended-command)
 '("~" "toggle side windows" window-toggle-side-windows)
 '("?" "meow cheatsheet" meow-cheatsheet)
 '("a" "code actions" nixmacs-code-actions)
 '("j" "jump to characters" avy-goto-char-timer)
 '("J" "jump to line" avy-goto-line)
 '("d" "duplicate" duplicate-dwim)
 '("S" "correct spelling" jinx-correct)
 '("u" "universal argument" meow-universal-argument)
 '("U" "undo tree" vundo))

(nixmacs-define-keys
 mode-specific-map
 '("A" "agent" nixmacs-agent-map)
 '("b" "buffer" nixmacs-buffer-map)
 '("e" "errors" nixmacs-errors-map)
 '("f" "file" nixmacs-file-map)
 '("i" "insert" nixmacs-insert-map)
 '("l" "code" nixmacs-code-map)
 '("n" "notes" nixmacs-notes-map)
 '("o" "open" nixmacs-open-map)
 '("p" "project" nixmacs-project-map)
 '("q" "quit" nixmacs-quit-map)
 '("r" "macros" nixmacs-macro-map)
 '("s" "search" nixmacs-search-map)
 '("t" "toggle" nixmacs-toggle-map)
 '("v" "git" nixmacs-git-map)
 '("w" "window" nixmacs-window-map)
 '("z" "folds" nixmacs-fold-map))

(keymap-global-set "C-." #'embark-act)
(keymap-global-set "<remap> <describe-function>" #'helpful-callable)
(keymap-global-set "<remap> <describe-variable>" #'helpful-variable)
(keymap-global-set "<remap> <describe-key>" #'helpful-key)
(keymap-global-set "<remap> <describe-command>" #'helpful-command)
(keymap-set meow-keymap "<remap> <describe-key>" #'helpful-key)

(setq windmove-allow-all-windows t)


(defvar nixmacs-keypad-hints nil)

(defun nixmacs-keypad-lookup ()
  "Return what Meow's keypad finds for its keys, trying the literal key last."
  (let ((def (meow--keypad-lookup-key (kbd (meow--keypad-format-keys nil)))))
    (if (and (not (keymapp def)) (not (commandp def t))
             (eq 'control (caar meow--keypad-keys)))
        (progn (setcar meow--keypad-keys (cons 'literal (cdar meow--keypad-keys)))
               (nixmacs-keypad-lookup))
      def)))

(defun nixmacs-keypad-run (typed)
  "Return the command Meow's keypad runs after SPC and TYPED, a list of keys."
  (let ((meow--keypad-keys nil) (meow--keypad-base-keymap nil)
        (meow--use-literal nil) (meow--use-meta nil) (meow--use-both nil))
    (catch 'done
      (while typed
        (let* ((key (pop typed))
               (event (aref (kbd key) 0)))
          (cond (meow--use-literal (push (cons 'literal key) meow--keypad-keys)
                                   (setq meow--use-literal nil))
                (meow--use-both (push (cons 'both key) meow--keypad-keys)
                                (setq meow--use-both nil))
                (meow--use-meta (push (cons 'meta key) meow--keypad-keys)
                                (setq meow--use-meta nil))
                ((and (equal event meow-keypad-meta-prefix)
                      (meow--keypad-has-sub-meta-keymap-p))
                 (setq meow--use-meta t))
                ((and (equal event meow-keypad-ctrl-meta-prefix)
                      (meow--keypad-has-sub-meta-keymap-p))
                 (setq meow--use-both t))
                ((and (equal event meow-keypad-literal-prefix) meow--keypad-keys)
                 (setq meow--use-literal t))
                (meow--keypad-keys (push (cons 'control key) meow--keypad-keys))
                ((alist-get event meow-keypad-start-keys)
                 (push (cons 'control (meow--parse-input-event
                                       (alist-get event meow-keypad-start-keys)))
                       meow--keypad-keys))
                (t (if-let* ((keymap (meow--get-leader-keymap)))
                       (setq meow--keypad-base-keymap keymap)
                     (setq meow--keypad-keys (meow--parse-string-to-keypad-keys
                                              meow-keypad-leader-dispatch)))
                   (push (cons 'literal key) meow--keypad-keys)))
          (unless (or meow--use-literal meow--use-meta meow--use-both)
            (let ((def (nixmacs-keypad-lookup)))
              (cond ((keymapp def))
                    ((commandp def t) (throw 'done (and (null typed) def)))
                    (t (throw 'done nil))))))))))

(defun nixmacs-keypad-key-options (event)
  "Return the ways to type EVENT after a keypad prefix, as lists of keys."
  (let ((mods (event-modifiers event))
        (base (single-key-description (event-basic-type event))))
    (cond ((null mods) (list (list (single-key-description event))
                             (list "SPC" (single-key-description event))))
          ((equal mods '(control)) (list (list base)))
          ((equal mods '(meta)) (list (list "m" base)))
          ((seq-set-equal-p mods '(control meta)) (list (list "g" base))))))

(defun nixmacs-keypad-candidates (keys)
  "Return the keypad key lists that might type KEYS, shortest first."
  (let* ((events (append keys nil))
         (first (car events))
         (heads (pcase first
                  (?\C-c (append (and (cadr events) (null (event-modifiers (cadr events)))
                                      (list (cons (list (single-key-description (cadr events)))
                                                  (cddr events))))
                                 (list (cons (list "c") (cdr events)))))
                  (?\C-x (list (cons (list "x") (cdr events))))
                  (?\C-h (list (cons (list "h") (cdr events))))
                  (_ (let ((mods (event-modifiers first)))
                       (when (or (equal mods '(meta)) (seq-set-equal-p mods '(control meta)))
                         (list (cons (car (nixmacs-keypad-key-options first))
                                     (cdr events)))))))))
    (sort (seq-mapcat
           (pcase-lambda (`(,head . ,rest))
             (let ((tails (list nil)))
               (dolist (event rest)
                 (let ((options (nixmacs-keypad-key-options event)))
                   (setq tails (and options
                                    (seq-mapcat (lambda (tail)
                                                  (mapcar (lambda (o) (append tail o)) options))
                                                tails)))))
               (mapcar (lambda (tail) (append head tail)) tails)))
           heads)
          (lambda (a b) (< (length a) (length b))))))

(defun nixmacs-keypad-description (keys)
  "Return KEYS as typed with SPC in Meow, or nil if the keypad can't type them."
  (when (and (bound-and-true-p meow-global-mode) (> (length keys) 0))
    (let ((nixmacs-keypad-hints nil)
          (keys (vconcat keys)))
      (with-current-buffer (if-let* (((minibufferp))
                                     (window (minibuffer-selected-window)))
                               (window-buffer window)
                             (current-buffer))
        (when-let* ((target (key-binding keys))
                    ((commandp target t)))
          (seq-some (lambda (typed)
                      (and (eq (nixmacs-keypad-run typed) target)
                           (string-join (cons "SPC" typed) " ")))
                    (nixmacs-keypad-candidates keys)))))))

(defun nixmacs-keypad-key-description (describe keys &optional prefix)
  "Call DESCRIBE on KEYS and PREFIX, using Meow keys inside hints."
  (or (and nixmacs-keypad-hints (null prefix)
           (ignore-errors (nixmacs-keypad-description keys)))
      (funcall describe keys prefix)))

(defun nixmacs-with-keypad-hints (function &rest args)
  "Call FUNCTION with ARGS, describing keys the Meow way."
  (let ((nixmacs-keypad-hints t))
    (apply function args)))

(defun nixmacs-helpful-global-keypad-hints (function command keymap &rest args)
  "Call FUNCTION on COMMAND, KEYMAP and ARGS, using Meow keys for `global-map'."
  (let ((nixmacs-keypad-hints (eq keymap global-map)))
    (apply function command keymap args)))

(advice-add 'key-description :around #'nixmacs-keypad-key-description)
(advice-add 'execute-extended-command--describe-binding-msg :around #'nixmacs-with-keypad-hints)
(with-eval-after-load 'marginalia
  (advice-add 'marginalia-annotate-binding :around #'nixmacs-with-keypad-hints))
(with-eval-after-load 'helpful
  (advice-add 'helpful--key-sequences :around #'nixmacs-helpful-global-keypad-hints)
  (advice-add 'helpful--format-commands :around #'nixmacs-with-keypad-hints))
(with-eval-after-load 'embark
  (advice-add 'embark-bindings :around #'nixmacs-with-keypad-hints))
