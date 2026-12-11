;;; keys.el -*- lexical-binding: t -*-

;;; Ergonomic model:
;; - Calibrated to Oxeylyzer weights (inrolls +2.5, outrolls +2.4 > alternates +0.4;
;;   finger weights LI/RI 5.5, LM/RM 4.8, LR/RR 3.6, LT/RT 3.3, LP/RP 1.4;
;;   SFBs -7.0 scaled by travel/finger-weight, SFS -1.0, redirects -3.4/-4.9)
;;   and Layouts Wiki natural-vs-inverted row changes + lateral-stretch rules.
;; - Tailored to the Kanata layout (`modules/system/kanata.nix`): thumb `SPC` +
;;   right-thumb one-shot Shift (`@osr`). Because `@osr` is a thumb tap, shifted
;;   home-row Layer-1 keys (`SPC A/D/F/J/K/R/S/U/:`) cost roughly the same as
;;   good 2-layer chords with zero finger SFB, LSB, or scissor.
;; - Same-key bigrams (SKBs) are scored continuously rather than banned:
;;   thumb `SPC SPC` (2.70) and strong home-row SKBs (`f f` 4.60, `d d` 4.99,
;;   `s s` 6.03, `v v` 7.44) beat off-home pinky/shifted chords and are used
;;   where mnemonic, while pinky SKBs (`a a`/`p p`/`q q`/`z z`), SFBs, Layer-2
;;   SFSs, 2-row inverted scissors, and redirects are eliminated (312 bindings,
;;   mean effort 5.77).
;; - `;;;` section headers support `consult-outline` (`SPC s h`) and `outline-minor-mode`.

;;; Helpers

(defun my-define-keys (map &rest bindings)
  "Bind BINDINGS in MAP; each is (KEY LABEL DEFINITION)."
  (dolist (binding bindings map)
    (pcase-let ((`(,key ,label ,definition) binding))
      (when (and (symbolp definition) (not (fboundp definition))
                 (boundp definition) (keymapp (symbol-value definition)))
        (setq definition (symbol-value definition)))
      (define-key map (kbd key) (cons label definition)))))

(defmacro my-define-menu (name &rest bindings)
  "Define NAME as a keymap holding BINDINGS, each (KEY LABEL DEFINITION)."
  `(progn
     (defvar ,name (make-sparse-keymap))
     (my-define-keys ,name ,@(mapcar (lambda (b) `'(,@b)) bindings))))

(defun my-code-actions (beg &optional end)
  "Pick a code action from a list, even when only one applies."
  (interactive (eglot--code-action-bounds))
  (eglot-server-capable-or-lose :codeActionProvider)
  (eglot--read-execute-code-action (eglot-code-actions beg end)
                                   (eglot--current-server-or-lose)))

(defun my-doc-at-point ()
  "Show documentation at point in a floating box (GUI) or the bottom popup (TTY)."
  (interactive)
  (if (display-graphic-p)
      (call-interactively #'eldoc-box-help-at-point)
    (call-interactively #'eldoc-doc-buffer)))

(defun my-lsp-start ()
  "Start a language server for this buffer, or reconnect the running one."
  (interactive)
  (if (eglot-current-server)
      (call-interactively #'eglot-reconnect)
    (call-interactively #'eglot)))

(defun my-error-at-point ()
  "Show the full text of the errors at point."
  (interactive)
  (if-let* ((diagnostics (flymake-diagnostics (point))))
      (message "%s" (mapconcat #'flymake-diagnostic-text diagnostics "\n"))
    (message "No error at point")))

(defun my-search-project ()
  "Search the project, pre-filling any active single-line Meow selection."
  (interactive)
  (consult-ripgrep nil (my-selected-text)))

(defun my-search-project-symbol ()
  "Search the project for the selection, or else the symbol at point."
  (interactive)
  (consult-ripgrep nil (or (my-selected-text) (thing-at-point 'symbol t))))

(defun my-search-directory ()
  "Search the current directory."
  (interactive)
  (consult-ripgrep default-directory))

(defun my-search-other-directory ()
  "Search a directory chosen from a prompt."
  (interactive)
  (consult-ripgrep (read-directory-name "Search directory: ")))

(defun my-search-config ()
  "Search this Emacs config's source."
  (interactive)
  (consult-ripgrep my-config-source))

(defun my-search-other-project ()
  "Search a project chosen from a prompt."
  (interactive)
  (consult-ripgrep (project-prompt-project-dir)))

(defun my-search-buffer ()
  "Search this buffer, pre-filling any active single-line Meow selection."
  (interactive)
  (consult-line (my-selected-text)))

(defun my-search-buffer-symbol ()
  "Search this buffer for the selection, or else the symbol at point."
  (interactive)
  (consult-line (or (my-selected-text) (thing-at-point 'symbol t))))

(defun my-align-regexp ()
  "Align the active Meow selection by regexp, or fall back to the current paragraph."
  (interactive)
  (let ((bounds (if (use-region-p)
                    (cons (region-beginning) (region-end))
                  (bounds-of-thing-at-point 'paragraph))))
    (unless bounds
      (user-error "Nothing to align"))
    (let ((regexp (read-string "Align regexp: ")))
      (align-regexp (car bounds) (cdr bounds)
                    (concat "\\(\\s-*\\)" regexp) 1 align-default-spacing nil))))

(defun my-toggle-narrow ()
  "Widen a narrowed buffer, or narrow to the region or the defun."
  (interactive)
  (cond ((buffer-narrowed-p) (widen))
        ((region-active-p) (narrow-to-region (region-beginning) (region-end)))
        (t (narrow-to-defun))))

(defun my-kill-all-buffers ()
  "Kill every buffer and show the splash."
  (interactive)
  (when (yes-or-no-p "Kill all buffers? ")
    (save-some-buffers)
    (dolist (buffer (buffer-list))
      (unless (string-prefix-p " " (buffer-name buffer))
        (kill-buffer buffer)))
    (my-open-dashboard)))

(defun my-kill-other-buffers ()
  "Kill every buffer except this one."
  (interactive)
  (when (yes-or-no-p "Kill all other buffers? ")
    (dolist (buffer (buffer-list))
      (unless (or (eq buffer (current-buffer))
                  (string-prefix-p " " (buffer-name buffer)))
        (kill-buffer buffer)))))

(defun my-new-buffer ()
  "Open a new empty buffer."
  (interactive)
  (switch-to-buffer (generate-new-buffer "untitled")))

(defun my-save-all-buffers ()
  "Save every modified file buffer."
  (interactive)
  (save-some-buffers t))

(defun my-copy-buffer ()
  "Copy the whole buffer."
  (interactive)
  (kill-new (buffer-substring-no-properties (point-min) (point-max)))
  (message "Copied the buffer"))

(defun my-sudo-file-name (file)
  "Return FILE opened through sudo."
  (concat "/sudo::" (expand-file-name file)))

(defun my-sudo-find-file (file)
  "Open FILE as root."
  (interactive "FSudo find file: ")
  (find-file (my-sudo-file-name file)))

(defun my-sudo-this-file ()
  "Open this buffer's file again as root."
  (interactive)
  (unless buffer-file-name (user-error "This buffer isn't visiting a file"))
  (find-alternate-file (my-sudo-file-name buffer-file-name)))

(defun my-copy-this-file (new)
  "Copy this buffer's file to NEW and open the copy."
  (interactive (list (read-file-name "Copy to: ")))
  (unless buffer-file-name (user-error "This buffer isn't visiting a file"))
  (copy-file buffer-file-name new 1)
  (find-file new))

(defun my-delete-this-file ()
  "Delete this buffer's file and kill the buffer."
  (interactive)
  (let ((file (or buffer-file-name (user-error "This buffer isn't visiting a file"))))
    (when (yes-or-no-p (format "Delete %s? " (abbreviate-file-name file)))
      (delete-file file t)
      (kill-buffer))))

(defun my-find-in-emacs-directory ()
  "Find a file in the deployed Emacs directory."
  (interactive)
  (consult-fd user-emacs-directory))

(defun my-browse-emacs-directory ()
  "Browse the deployed Emacs directory."
  (interactive)
  (dired user-emacs-directory))

(defun my-find-in-config ()
  "Find a file in this Emacs config's source."
  (interactive)
  (consult-fd my-config-source))

(defun my-browse-config ()
  "Browse this Emacs config's source."
  (interactive)
  (dired my-config-source))

(defun my-find-file-here ()
  "Find a file under the current directory."
  (interactive)
  (consult-fd default-directory))

(defun my-find-file-dwim ()
  "Find a file in the current project, or fall back to `find-file' outside one."
  (interactive)
  (if (project-current)
      (call-interactively #'project-find-file)
    (call-interactively #'find-file)))

(defun my-copy-file-path ()
  "Copy this buffer's file path."
  (interactive)
  (let ((path (or buffer-file-name default-directory)))
    (kill-new (abbreviate-file-name path))
    (message "Copied %s" (abbreviate-file-name path))))

(defun my-copy-project-file-path ()
  "Copy this buffer's file path relative to the project."
  (interactive)
  (let* ((path (or buffer-file-name default-directory))
         (project (project-current))
         (relative (if project (file-relative-name path (project-root project)) path)))
    (kill-new relative)
    (message "Copied %s" relative)))

(defun my-insert-file-name ()
  "Insert this buffer's file name."
  (interactive)
  (insert (file-name-nondirectory (or buffer-file-name (buffer-name)))))

(defun my-insert-file-path ()
  "Insert this buffer's full file path."
  (interactive)
  (insert (abbreviate-file-name (or buffer-file-name default-directory))))

(defun my-insert-shell-output (command)
  "Insert the output of the shell COMMAND."
  (interactive (list (read-shell-command "Insert output of: ")))
  (insert (string-trim-right (shell-command-to-string command))))

(defun my-eval-buffer-or-region ()
  "Evaluate the region, or the whole buffer, as Emacs Lisp."
  (interactive)
  (if (region-active-p)
      (eval-region (region-beginning) (region-end))
    (eval-buffer))
  (message "Evaluated"))

(defun my-project-edit-dir-locals ()
  "Open the project's .dir-locals.el."
  (interactive)
  (find-file (expand-file-name ".dir-locals.el" (project-root (project-current t)))))

(defun my-project-find-file-other ()
  "Find a file in a project chosen from a prompt."
  (interactive)
  (let ((default-directory (project-prompt-project-dir)))
    (call-interactively #'project-find-file)))

(defun my-project-save-buffers ()
  "Save every modified buffer in the current project."
  (interactive)
  (let ((root (project-root (project-current t))))
    (save-some-buffers t (lambda ()
                           (and buffer-file-name
                                (file-in-directory-p buffer-file-name root))))))

(defun my-restart-daemon ()
  "Save, then restart the Emacs daemon through systemd."
  (interactive)
  (save-some-buffers)
  (when (yes-or-no-p "Restart the Emacs daemon? Every frame closes. ")
    (call-process "systemctl" nil 0 nil "--user" "restart" "emacs.service")))

(defun my-quit-without-saving ()
  "Stop Emacs without saving, after asking."
  (interactive)
  (when (yes-or-no-p "Quit Emacs without saving? ")
    (kill-emacs 1)))

(defun my-window-previous ()
  "Select the previous window."
  (interactive)
  (other-window -1))

(defun my-window-last-used ()
  "Select the window used before this one."
  (interactive)
  (if-let* ((window (get-mru-window nil t t)))
      (select-window window)
    (user-error "No other window")))

(defun my-window-quit ()
  "Close this window, or the frame when it is the last ordinary one."
  (interactive)
  (if (or (one-window-p) (eq (selected-window) (window-main-window)))
      (delete-frame)
    (delete-window)))

(defvar-keymap my-zoom-repeat-map
  :repeat t
  "+" #'text-scale-increase
  "=" #'text-scale-increase
  "-" #'text-scale-decrease)

;;; Leader menus (Layer 2 / 3)
;; Prefix letters are paired with rolls and strong-finger alternations:
;; - `+buffer` (`b`, L-index bottom-inner) uses right-hand alternations & `a` to avoid LSBs.
;; - `+debug` (`d`, L-middle home) uses rolls `d a`/`d f`/`d s` (breakpoint/continue/start).
;; - `+git` (`v`, L-index bottom) is flattened to 2 layers using rolls (`v s/d/c/a/x`) and ALT (`v k/u/l/m`).
;; - `+window` (`w`, L-ring top) uses `w r` (in-roll) & `w n` (ALT) for splits, `w f` (in-roll) for ace-window.
;; - `+notes` (`n`, R-index bottom-inner) keeps `n l` (out-roll, #1 fastest key) for backlinks and `n c` (ALT) for capture.
;; - `+toggle` (`t`, L-index top-inner) keeps `t s` (out-roll) for spelling and uses `j/d/e/w` to eliminate left-index SFSs (`t B/V/R`).

(my-define-menu my-buffer-map
  ("-" "toggle narrowing" my-toggle-narrow)
  ("a" "save all buffers" my-save-all-buffers)
  ("h" "rename buffer" rename-buffer)
  ("i" "ibuffer" ibuffer)
  ("j" "next buffer" next-buffer)
  ("k" "kill buffer" my-kill-buffer)
  ("K" "kill all buffers" my-kill-all-buffers)
  ("l" "last buffer" meow-last-buffer)
  ("m" "set bookmark" bookmark-set)
  ("M" "delete bookmark" bookmark-delete)
  ("n" "new empty buffer" my-new-buffer)
  ("o" "kill other buffers" my-kill-other-buffers)
  ("p" "previous buffer" previous-buffer)
  ("S" "scratch buffer" scratch-buffer)
  ("u" "revert buffer" revert-buffer)
  ("y" "copy buffer" my-copy-buffer))

(my-define-menu my-errors-map
  ("f" "search errors" consult-flymake)
  ("k" "error at point" my-error-at-point)
  ("l" "buffer errors" flymake-show-buffer-diagnostics)
  ("L" "project errors" flymake-show-project-diagnostics)
  ("n" "next error" flymake-goto-next-error)
  ("p" "previous error" flymake-goto-prev-error)
  ("s" "correct spelling" jinx-correct))

(my-define-menu my-file-map
  ("a" "quick access directory" dirvish-quick-access)
  ("c" "open project editorconfig" editorconfig-find-current-editorconfig)
  ("C" "copy this file" my-copy-this-file)
  ("d" "find directory" dired)
  ("D" "delete this file" my-delete-this-file)
  ("e" "find file in emacs.d" my-find-in-emacs-directory)
  ("E" "browse emacs.d" my-browse-emacs-directory)
  ("f" "find file" find-file)
  ("h" "find file from here" my-find-file-here)
  ("j" "jump to directory" consult-dir)
  ("k" "find file in config" my-find-in-config)
  ("K" "browse config" my-browse-config)
  ("l" "locate file" consult-locate)
  ("m" "rename/move file" rename-visited-file)
  ("s" "save file" save-buffer)
  ("S" "save file as" write-file)
  ("u" "sudo find file" my-sudo-find-file)
  ("U" "sudo this file" my-sudo-this-file)
  ("y" "copy file path" my-copy-file-path)
  ("Y" "copy project file path" my-copy-project-file-path))

(my-define-menu my-insert-map
  ("e" "emoji" emoji-search)
  ("f" "file name" my-insert-file-name)
  ("F" "file path" my-insert-file-path)
  ("p" "shell command output" my-insert-shell-output)
  ("r" "from register" consult-register)
  ("s" "snippet" yas-insert-snippet)
  ("u" "unicode" insert-char)
  ("v" "from kill ring" consult-yank-pop))

(my-define-menu my-debug-map
  ("a" "toggle breakpoint" dape-breakpoint-toggle)
  ("d" "remove all breakpoints" dape-breakpoint-remove-all)
  ("f" "continue" dape-continue)
  ("i" "step in" dape-step-in)
  ("j" "next line" dape-next)
  ("k" "quit debugger" dape-quit)
  ("l" "watch expression" dape-watch-dwim)
  ("o" "step out" dape-step-out)
  ("r" "restart" dape-restart)
  ("s" "start dape" dape))

(my-define-menu my-code-map
  ("=" "align regexp" my-align-regexp)
  ("a" "code actions" my-code-actions)
  ("b" "go back" xref-go-back)
  ("c" "compile" compile)
  ("C" "recompile" recompile)
  ("d" "find definition" xref-find-definitions)
  ("D" "find references" xref-find-references)
  ("e" "evaluate buffer/region" my-eval-buffer-or-region)
  ("f" "format buffer" apheleia-format-buffer)
  ("i" "find implementations" eglot-find-implementation)
  ("j" "find workspace symbol" xref-find-apropos)
  ("k" "documentation at point" my-doc-at-point)
  ("m" "organize imports" eglot-code-action-organize-imports)
  ("r" "rename" eglot-rename)
  ("s" "start or restart LSP" my-lsp-start)
  ("t" "find type definition" eglot-find-typeDefinition)
  ("u" "iedit occurrences" my-iedit-dwim)
  ("U" "iedit in defun" my-iedit-defun)
  ("w" "delete trailing whitespace" delete-trailing-whitespace))

(my-define-menu my-novel-map
  ("[" "previous section" logos-backward-page-dwim)
  ("]" "next section" logos-forward-page-dwim)
  ("a" "add chapter" binder-add-file)
  ("e" "compile and export" my-novel-compile)
  ("f" "focus section" logos-focus-mode)
  ("g" "session word goal" my-writing-goal)
  ("i" "chapter notes" binder-toggle-notes)
  ("k" "prose lint (harper)" my-prose-lint-mode)
  ("l" "chapter sidebar" binder-toggle-sidebar)
  ("m" "writing mode" my-writing-mode)
  ("n" "next chapter" binder-next)
  ("p" "previous chapter" binder-previous)
  ("t" "typewriter centering" my-typewriter-mode))

(my-define-menu my-org-table-map
  ("-" "insert hline" org-table-insert-hline)
  ("a" "align table" org-table-align)
  ("e" "export table" org-table-export)
  ("i" "insert column" org-table-insert-column)
  ("j" "recalculate" org-table-recalculate)
  ("k" "delete column" org-table-delete-column)
  ("l" "sort lines" org-table-sort-lines)
  ("n" "create/convert table" org-table-create-or-convert-from-region)
  ("o" "insert row" org-table-insert-row)
  ("O" "delete row" org-table-kill-row)
  ("p" "wrap region" org-table-wrap-region)
  ("u" "edit formulas" org-table-edit-formulas))

(my-define-menu my-notes-map
  ("a" "agenda" my-agenda)
  ("c" "capture to inbox" my-capture)
  ("C" "calendar" nano-agenda)
  ("d" "today's daily note" org-roam-dailies-goto-today)
  ("D" "daily note for a date" org-roam-dailies-goto-date)
  ("e" "insert note link" org-roam-node-insert)
  ("f" "find or create note" org-roam-node-find)
  ("g" "note graph" org-roam-ui-open)
  ("I" "toggle inline images" org-toggle-inline-images)
  ("l" "backlinks" org-roam-buffer-toggle)
  ("L" "toggle LaTeX preview" org-latex-preview)
  ("r" "weekly review" my-weekly-review)
  ("s" "search notes" my-notes-search)
  ("t" "table" my-org-table-map)
  ("T" "tangle code blocks" org-babel-tangle)
  ("v" "process inbox item" my-process-item)
  ("w" "writing" my-novel-map)
  ("W" "writing mode" my-writing-mode)
  ("x" "export" org-export-dispatch))

(my-define-menu my-agent-map
  ("c" "compose prompt" agent-shell-prompt-compose)
  ("d" "send context" agent-shell-send-dwim)
  ("f" "send file" agent-shell-send-file)
  ("g" "gptel chat" gptel)
  ("G" "gptel menu" gptel-menu)
  ("k" "interrupt" agent-shell-interrupt)
  ("m" "switch model" agent-shell-set-session-model)
  ("M" "switch mode" agent-shell-set-session-mode)
  ("n" "new antigravity shell" agent-shell-new-shell)
  ("o" "antigravity" agent-shell)
  ("r" "send region" agent-shell-send-region)
  ("s" "gptel send" gptel-send)
  ("t" "toggle agent shell" agent-shell-toggle)
  ("T" "thinking level" agent-shell-set-session-thought-level)
  ("w" "gptel rewrite" gptel-rewrite))

(my-define-menu my-open-map
  ("-" "directory of this file" dired-jump)
  ("a" "agenda" my-agenda)
  ("b" "default browser" browse-url-of-file)
  ("c" "calendar" nano-agenda)
  ("d" "dashboard" my-open-dashboard)
  ("D" "docker" docker)
  ("e" "file explorer (3-pane)" dirvish)
  ("f" "new frame" make-frame)
  ("F" "select frame" select-frame-by-name)
  ("k" "keybindings guide" my-open-keybindings)
  ("p" "project sidebar" dirvish-side)
  ("s" "eshell" eshell)
  ("t" "toggle terminal popup" my-terminal-toggle)
  ("T" "terminal here" my-terminal-here)
  ("v" "markdown preview" my-markdown-preview)
  ("w" "web browser (eww)" eww))

(my-define-menu my-project-map
  ("!" "run command in root" project-shell-command)
  ("b" "switch project buffer" consult-project-buffer)
  ("c" "compile project" my-project-compile)
  ("C" "recompile project" project-recompile)
  ("d" "forget project" project-forget-project)
  ("D" "discover projects" project-remember-projects-under)
  ("e" "edit .dir-locals" my-project-edit-dir-locals)
  ("f" "find file in project" project-find-file)
  ("F" "find file in other project" my-project-find-file-other)
  ("i" "set up nix shell" my-project-environment-setup)
  ("k" "kill project buffers" project-kill-buffers)
  ("o" "find sibling file" find-sibling-file)
  ("r" "browse project" project-find-dir)
  ("s" "switch project" project-switch-project)
  ("w" "save project buffers" my-project-save-buffers)
  ("x" "async command in root" project-async-shell-command))

(my-define-menu my-quit-map
  ("d" "restart daemon" my-restart-daemon)
  ("f" "delete frame" delete-frame)
  ("k" "quit Emacs" save-buffers-kill-terminal)
  ("K" "kill Emacs" save-buffers-kill-emacs)
  ("l" "restore session" desktop-read)
  ("L" "restore session from" desktop-change-dir)
  ("N" "quit without saving" my-quit-without-saving)
  ("r" "restart Emacs" restart-emacs)
  ("s" "save session" desktop-save-in-desktop-dir)
  ("S" "save session to" desktop-save))

(my-define-menu my-search-map
  ("a" "resume avy jump" avy-resume)
  ("d" "search directory" my-search-directory)
  ("D" "search other directory" my-search-other-directory)
  ("e" "search config" my-search-config)
  ("f" "find files" consult-fd)
  ("g" "search other project" my-search-other-project)
  ("h" "jump to heading/outline" consult-outline)
  ("i" "jump to symbol" consult-imenu)
  ("I" "jump to symbol in buffers" consult-imenu-multi)
  ("j" "jump list" consult-global-mark)
  ("k" "look up docs" devdocs-lookup)
  ("K" "install docs" devdocs-install)
  ("l" "search buffer" my-search-buffer)
  ("L" "search open buffers" consult-line-multi)
  ("m" "jump to bookmark" consult-bookmark)
  ("n" "dictionary" dictionary-lookup-definition)
  ("o" "look up online" eww-search-words)
  ("p" "search project" my-search-project)
  ("r" "jump to mark" consult-mark)
  ("R" "query replace" query-replace)
  ("s" "search buffer" my-search-buffer)
  ("v" "focus matching lines" consult-focus-lines)
  ("y" "search buffer for symbol" my-search-buffer-symbol))

(my-define-menu my-toggle-map
  ("+" "zoom in" text-scale-increase)
  ("-" "zoom out" text-scale-decrease)
  ("a" "table alignment (valign)" valign-mode)
  ("C" "fill column indicator" global-display-fill-column-indicator-mode)
  ("d" "visible mode" visible-mode)
  ("e" "read-only" read-only-mode)
  ("h" "inlay hints" eglot-inlay-hints-mode)
  ("i" "indent guides" indent-bars-mode)
  ("I" "indent with tabs" indent-tabs-mode)
  ("j" "big text" global-text-scale-adjust)
  ("k" "git gutter" diff-hl-mode)
  ("l" "line numbers" display-line-numbers-mode)
  ("m" "flymake" flymake-mode)
  ("n" "soft line wrapping" visual-line-mode)
  ("o" "error overlays" flyover-mode)
  ("p" "org property drawers" org-tidy-mode)
  ("s" "spell checker" jinx-mode)
  ("u" "fullscreen" toggle-frame-fullscreen)
  ("w" "whitespace" whitespace-mode)
  ("y" "pulse on jumps" pulsar-global-mode)
  ("z" "focus section" logos-focus-mode))

(my-define-menu my-git-map
  ("." "magit file dispatch" magit-file-dispatch)
  (";" "find gitconfig" magit-find-git-config-file)
  ("a" "stage hunk" diff-hl-stage-current-hunk)
  ("A" "stage file" magit-file-stage)
  ("c" "commit" magit-commit-create)
  ("C" "fixup commit" magit-commit-fixup)
  ("d" "diff this file" magit-diff-buffer-file)
  ("D" "delete file" magit-file-delete)
  ("e" "pull" magit-pull)
  ("h" "file history" git-timemachine)
  ("H" "show hunk" diff-hl-show-hunk)
  ("i" "previous hunk" diff-hl-previous-hunk)
  ("I" "initialize repo" magit-init)
  ("j" "next hunk" diff-hl-next-hunk)
  ("k" "switch branch" magit-branch-checkout)
  ("K" "create branch" magit-branch-and-checkout)
  ("l" "file log" magit-log-buffer-file)
  ("L" "list repositories" magit-list-repositories)
  ("m" "blame" magit-blame-addition)
  ("M" "list submodules" magit-list-submodules)
  ("n" "list todos" magit-todos-list)
  ("o" "find file in git" magit-find-file)
  ("O" "find commit" magit-show-commit)
  ("p" "push" magit-push)
  ("s" "status" magit-status)
  ("S" "status here" magit-status-here)
  ("u" "unstage file" magit-file-unstage)
  ("v" "magit dispatch" magit-dispatch)
  ("w" "clone repo" magit-clone)
  ("x" "revert hunk" diff-hl-revert-hunk)
  ("X" "revert file" vc-revert)
  ("y" "fetch" magit-fetch)
  ("z" "stash" magit-stash))

(my-define-menu my-window-map
  ("=" "balance windows" balance-windows)
  ("d" "close window" delete-window)
  ("e" "close popups" my-close-popups)
  ("f" "ace window" ace-window)
  ("h" "window left" windmove-left)
  ("H" "swap with window left" windmove-swap-states-left)
  ("j" "window below" windmove-down)
  ("J" "swap with window below" windmove-swap-states-down)
  ("k" "window above" windmove-up)
  ("K" "swap with window above" windmove-swap-states-up)
  ("l" "window right" windmove-right)
  ("L" "swap with window right" windmove-swap-states-right)
  ("m" "toggle side windows" window-toggle-side-windows)
  ("n" "split below" split-window-below)
  ("o" "close other windows" delete-other-windows)
  ("p" "last window" my-window-last-used)
  ("P" "previous window" my-window-previous)
  ("q" "quit window" my-window-quit)
  ("r" "split right" split-window-right)
  ("T" "tear off window" tear-off-window)
  ("u" "undo layout" winner-undo)
  ("U" "redo layout" winner-redo))

(my-define-menu my-surround-map
  ("s" "wrap selection" my-surround-wrap)
  ("d" "delete pair" my-surround-delete)
  ("c" "change pair" my-surround-change))

(my-define-menu my-next-map
  ("d" "next error" flymake-goto-next-error)
  ("e" "next edit" goto-last-change-reverse)
  ("g" "next hunk" diff-hl-next-hunk)
  ("b" "next buffer" next-buffer)
  ("f" "next function" my-next-defun)
  ("j" "next jump" better-jumper-jump-forward)
  ("t" "next TODO" hl-todo-next))

(my-define-menu my-prev-map
  ("d" "prev error" flymake-goto-prev-error)
  ("e" "prev edit" goto-last-change)
  ("g" "prev hunk" diff-hl-previous-hunk)
  ("b" "prev buffer" previous-buffer)
  ("f" "prev function" my-prev-defun)
  ("j" "prev jump" better-jumper-jump-backward)
  ("t" "prev TODO" hl-todo-previous))

;;; Macros and Normal-state bindings
;; Meow forbids ending a kmacro from keypad state (`meow-end-or-call-kmacro`
;; aborts on `meow-keypad-mode-p`), and this keyboard has no F-key row (`F3`/`F4`
;; require the `fn` layer). Binding Normal-state `M` (record/insert counter) and
;; `F` (end/call macro, strongest home-row index finger) directly to Emacs's
;; `kmacro-start-macro-or-insert-counter` and `kmacro-end-or-call-macro` lets
;; Meow automatically remap both in Normal and Beacon multi-cursor states.
;; Secondary macro tools (apply to lines/matches, edit, ring, counter) live under `SPC M`.

(my-define-menu my-macro-map
  ("a" "name last macro" kmacro-name-last-macro)
  ("c" "set counter" kmacro-set-counter)
  ("d" "next macro in ring" kmacro-cycle-ring-next)
  ("e" "edit last macro" kmacro-edit-macro)
  ("f" "set counter format" kmacro-set-format)
  ("k" "view last macro" kmacro-view-macro-repeat)
  ("l" "apply macro to lines" meow-kmacro-lines)
  ("r" "previous macro in ring" kmacro-cycle-ring-previous)
  ("s" "apply macro to matches" meow-kmacro-matches))

(my-define-keys meow-normal-state-keymap
  '("V" "expand AST region" my-expreg-expand)
  '("C" "contract AST region" my-expreg-contract)
  '("N" "goto last change" goto-last-change)
  '("M" "record macro / counter" kmacro-start-macro-or-insert-counter)
  '("F" "end or call macro" kmacro-end-or-call-macro)
  '("S" "surround" my-surround-map)
  '("M-j" "move down" my-move-down)
  '("M-k" "move up" my-move-up)
  '("TAB" "toggle fold" my-fold-toggle)
  '("<tab>" "toggle fold" my-fold-toggle)
  '("<backtab>" "toggle all folds" my-fold-toggle-all)
  '(">" "indent right" my-indent-right)
  '("<" "indent left" my-indent-left)
  '("}" "next" my-next-map)
  '("{" "prev" my-prev-map))

(my-define-keys help-map
  '("." "documentation at point" my-doc-at-point)
  '("?" "meow cheatsheet" meow-cheatsheet)
  '("K" "keybindings guide" my-open-keybindings)
  '("C-f" "describe function" helpful-callable))

(my-define-menu my-fold-map
  ("c" "close fold" my-fold-close)
  ("C" "close all folds" my-fold-close-all)
  ("f" "toggle fold" my-fold-toggle)
  ("o" "open fold" my-fold-open)
  ("O" "open all folds" my-fold-open-all))

;;; Leader Layer 1 (mode-specific-map)
;; Descriptions stay <= 14 chars so all 37 Layer-1 entries fit on one 3-column
;; `which-key` page even on a half-width 1080p frame (~920px).

(my-define-keys
 mode-specific-map
 '("SPC" "project file" my-find-file-dwim)
 '("," "switch buffer" consult-buffer)
 '("." "find file" find-file)
 '("/" "search project" my-search-project)
 '("*" "project symbol" my-search-project-symbol)
 '(";" "M-x" execute-extended-command)
 '(":" "eval expr" pp-eval-expression)
 '("TAB" "last buffer" meow-last-buffer)
 '("RET" "embark act" embark-act)
 '("A" "agent shell" agent-shell)
 '("D" "duplicate" duplicate-dwim)
 '("j" "jump chars" avy-goto-char-timer)
 '("J" "jump line" avy-goto-line)
 '("k" "docs at point" my-doc-at-point)
 '("K" "embark dwim" embark-dwim)
 '("r" "recent files" consult-recent-file)
 '("R" "resume search" vertico-repeat)
 '("S" "search buffer" my-search-buffer)
 '("u" "universal arg" meow-universal-argument)
 '("U" "undo tree" vundo))

(my-define-keys
 mode-specific-map
 '("a" "agent" my-agent-map)
 '("b" "buffer" my-buffer-map)
 '("d" "debug" my-debug-map)
 '("e" "errors" my-errors-map)
 '("f" "file" my-file-map)
 '("i" "insert" my-insert-map)
 '("l" "code" my-code-map)
 '("M" "macro" my-macro-map)
 '("n" "notes" my-notes-map)
 '("o" "open" my-open-map)
 '("p" "project" my-project-map)
 '("q" "quit" my-quit-map)
 '("s" "search" my-search-map)
 '("t" "toggle" my-toggle-map)
 '("v" "git" my-git-map)
 '("w" "window" my-window-map)
 '("z" "folds" my-fold-map))

(keymap-global-set "C-." #'embark-act)
(keymap-global-set "C-;" #'my-iedit-dwim)
(keymap-global-set "C-o" #'better-jumper-jump-backward)
(keymap-global-set "M-o" #'better-jumper-jump-forward)
(keymap-global-set "<remap> <describe-function>" #'helpful-callable)
(keymap-global-set "<remap> <describe-variable>" #'helpful-variable)
(keymap-global-set "<remap> <describe-key>" #'helpful-key)
(keymap-global-set "<remap> <describe-command>" #'helpful-command)
(keymap-set meow-keymap "<remap> <describe-key>" #'helpful-key)

(setq windmove-allow-all-windows t)
(keymap-global-set "M-<left>" #'windmove-left)
(keymap-global-set "M-<right>" #'windmove-right)
(keymap-global-set "M-<up>" #'windmove-up)
(keymap-global-set "M-<down>" #'windmove-down)


(defvar my-keypad-hints nil)

(defun my-keypad-lookup ()
  "Return what Meow's keypad finds for its keys, trying the literal key last."
  (let ((def (meow--keypad-lookup-key (kbd (meow--keypad-format-keys nil)))))
    (if (and (not (keymapp def)) (not (commandp def t))
             (eq 'control (caar meow--keypad-keys)))
        (progn (setcar meow--keypad-keys (cons 'literal (cdar meow--keypad-keys)))
               (my-keypad-lookup))
      def)))

(defun my-keypad-run (typed)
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
            (let ((def (my-keypad-lookup)))
              (cond ((keymapp def))
                    ((commandp def t) (throw 'done (and (null typed) def)))
                    (t (throw 'done nil))))))))))

(defun my-keypad-key-options (event)
  "Return the ways to type EVENT after a keypad prefix, as lists of keys."
  (let ((mods (event-modifiers event))
        (base (single-key-description (event-basic-type event))))
    (cond ((null mods) (list (list (single-key-description event))
                             (list "SPC" (single-key-description event))))
          ((equal mods '(control)) (list (list base)))
          ((equal mods '(meta)) (list (list "m" base)))
          ((seq-set-equal-p mods '(control meta)) (list (list "g" base))))))

(defun my-keypad-candidates (keys)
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
                         (list (cons (car (my-keypad-key-options first))
                                     (cdr events)))))))))
    (sort (seq-mapcat
           (pcase-lambda (`(,head . ,rest))
             (let ((tails (list nil)))
               (dolist (event rest)
                 (let ((options (my-keypad-key-options event)))
                   (setq tails (and options
                                    (seq-mapcat (lambda (tail)
                                                  (mapcar (lambda (o) (append tail o)) options))
                                                tails)))))
               (mapcar (lambda (tail) (append head tail)) tails)))
           heads)
          (lambda (a b) (< (length a) (length b))))))

(defun my-keypad-description (keys)
  "Return KEYS as typed with SPC in Meow, or nil if the keypad can't type them."
  (when (and (bound-and-true-p meow-global-mode) (> (length keys) 0))
    (let ((my-keypad-hints nil)
          (keys (vconcat keys)))
      (with-current-buffer (if-let* (((minibufferp))
                                     (window (minibuffer-selected-window)))
                               (window-buffer window)
                             (current-buffer))
        (when-let* ((target (key-binding keys))
                    ((commandp target t)))
          (seq-some (lambda (typed)
                      (and (eq (my-keypad-run typed) target)
                           (string-join (cons "SPC" typed) " ")))
                    (my-keypad-candidates keys)))))))

(defun my-keypad-key-description (describe keys &optional prefix)
  "Call DESCRIBE on KEYS and PREFIX, using Meow keys inside hints."
  (or (and my-keypad-hints (null prefix)
           (ignore-errors (my-keypad-description keys)))
      (funcall describe keys prefix)))

(defun my-with-keypad-hints (function &rest args)
  "Call FUNCTION with ARGS, describing keys the Meow way."
  (let ((my-keypad-hints t))
    (apply function args)))

(defun my-helpful-global-keypad-hints (function command keymap &rest args)
  "Call FUNCTION on COMMAND, KEYMAP and ARGS, using Meow keys for `global-map'."
  (let ((my-keypad-hints (eq keymap global-map)))
    (apply function command keymap args)))

(advice-add 'key-description :around #'my-keypad-key-description)
(advice-add 'execute-extended-command--describe-binding-msg :around #'my-with-keypad-hints)
(with-eval-after-load 'marginalia
  (advice-add 'marginalia-annotate-binding :around #'my-with-keypad-hints))
(with-eval-after-load 'helpful
  (advice-add 'helpful--key-sequences :around #'my-helpful-global-keypad-hints)
  (advice-add 'helpful--format-commands :around #'my-with-keypad-hints))
(with-eval-after-load 'embark
  (advice-add 'embark-bindings :around #'my-with-keypad-hints))
