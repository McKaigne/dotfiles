;;; dev.el -*- lexical-binding: t -*-

(setq treesit-auto-install-grammar 'never
      treesit-font-lock-level 4)
(setopt treesit-enabled-modes
        '(c-ts-mode c++-ts-mode c-or-c++-ts-mode rust-ts-mode python-ts-mode
          go-ts-mode go-mod-ts-mode bash-ts-mode yaml-ts-mode
          toml-ts-mode json-ts-mode cmake-ts-mode dockerfile-ts-mode))

(dolist (entry '(("\\.html?\\'" . html-ts-mode)
                 ("\\.rs\\'" . rust-ts-mode)
                 ("\\.go\\'" . go-ts-mode)
                 ("/go\\.mod\\'" . go-mod-ts-mode)
                 ("\\.ya?ml\\'" . yaml-ts-mode)
                 ("\\.toml\\'" . toml-ts-mode)
                 ("\\.json\\'" . json-ts-mode)
                 ("\\(?:Dockerfile\\(?:\\..*\\)?\\|\\.[Dd]ockerfile\\)\\'" . dockerfile-ts-mode)
                 ("\\(?:CMakeLists\\.txt\\|\\.cmake\\)\\'" . cmake-ts-mode)))
  (add-to-list 'auto-mode-alist entry))

(setq find-sibling-rules
      '(("\\([^/]+\\)\\.\\(?:c\\|cc\\|cpp\\|cxx\\)\\'" "\\1.\\(?:h\\|hh\\|hpp\\|hxx\\)\\'")
        ("\\([^/]+\\)\\.\\(?:h\\|hh\\|hpp\\|hxx\\)\\'" "\\1.\\(?:c\\|cc\\|cpp\\|cxx\\)\\'")))

(defun deus-go-tab-indent ()
  "Indent Go and templ one tab per level, as gofmt does, whatever `tab-width' is."
  (setq-local go-ts-mode-indent-offset tab-width))

(add-hook 'go-ts-mode-hook #'deus-go-tab-indent)
(add-hook 'templ-ts-mode-hook #'deus-go-tab-indent)

(use-package nix-ts-mode
  :mode "\\.nix\\'")

(use-package templ-ts-mode
  :mode "\\.templ\\'"
  :init
  (pcase-dolist (`(,check . ,node) '((go-ts-mode--iota-query-supported-p . iota)
                                     (go-ts-mode--method-elem-supported-p . method_elem)))
    (unless (fboundp check)
      (defalias check (lambda () (treesit-query-valid-p 'templ `((,node) @x)))
        (format "Whether the templ grammar has Go's `%s' node; Emacs 31 dropped this check."
                node))))
  (with-eval-after-load 'js
    (dolist (rules '(js--treesit-indent-rules js--treesit-font-lock-settings))
      (unless (boundp rules)
        (set rules (funcall rules)))))
  :config
  (defun deus-templ-primary-parser ()
    "Make templ the primary parser; Emacs 31 can't guess it from a function range rule."
    (setq-local treesit-primary-parser (treesit-parser-create 'templ)))
  (advice-add 'templ-ts--setup :before #'deus-templ-primary-parser))

(use-package fish-mode
  :mode ("\\.fish\\'" "/fish_funced\\..*\\'"))

(use-package markdown-mode
  :mode (("\\.md\\'" . markdown-mode)
         ("\\.markdown\\'" . markdown-mode)
         ("README\\.md\\'" . gfm-mode))
  :custom
  (markdown-fontify-code-blocks-natively t)
  (markdown-italic-underscore t)
  (markdown-asymmetric-header t)
  (markdown-make-gfm-checkboxes-buttons t)
  (markdown-gfm-uppercase-checkbox t)
  (markdown-command '("cmark-gfm" "--unsafe" "--extension" "table"
                      "--extension" "strikethrough" "--extension" "autolink"
                      "--extension" "tasklist")))

(use-package latex
  :ensure nil
  :defer t
  :hook ((LaTeX-mode . LaTeX-math-mode)
         (LaTeX-mode . turn-on-reftex)
         (LaTeX-mode . turn-on-cdlatex)
         (LaTeX-mode . eglot-ensure))
  :custom
  (TeX-auto-save t)
  (TeX-parse-self t)
  (TeX-save-query nil)
  (TeX-PDF-mode t)
  (TeX-source-correlate-mode t)
  (TeX-source-correlate-method 'synctex)
  (TeX-source-correlate-start-server t)
  (TeX-view-program-selection '((output-pdf "PDF Tools")))
  (reftex-plug-into-AUCTeX t)
  :config
  (add-hook 'TeX-after-compilation-finished-functions #'TeX-revert-document-buffer)
  (with-eval-after-load 'eglot
    (add-to-list 'eglot-server-programs '((LaTeX-mode latex-mode tex-mode) . ("texlab")))))

(use-package cdlatex
  :commands (turn-on-cdlatex turn-on-org-cdlatex))

(defun deus-eglot-ensure-margin ()
  "Keep enough left margin in Eglot buffers for the code-action indicator."
  (when eglot--managed-mode
    (let ((w (max (or left-margin-width 0) 2)))
      (setq-local left-margin-width w)
      (dolist (win (get-buffer-window-list (current-buffer) nil t))
        (set-window-margins win w (cdr (window-margins win)))))))

(use-package eglot
  :hook ((c-ts-mode c++-ts-mode c-or-c++-ts-mode rust-ts-mode python-ts-mode
          go-ts-mode go-mod-ts-mode html-ts-mode templ-ts-mode nix-ts-mode
          cmake-ts-mode toml-ts-mode dockerfile-ts-mode)
         . eglot-ensure)
  :hook (eglot-managed-mode . deus-eglot-ensure-margin)
  :custom
  (eglot-autoshutdown t)
  (eglot-sync-connect nil)
  (eglot-events-buffer-config '(:size 0 :format short))
  (eglot-send-changes-idle-time 0.5)
  (eglot-connect-timeout 30)
  (eglot-extend-to-xref t)
  ;; Keep code actions off the left fringe so they never collide with `diff-hl'.
  (eglot-code-action-indications '(eldoc-hint margin))
  :config
  (setq eglot-code-action-indicator
        (if (fboundp 'nerd-icons-mdicon)
            (nerd-icons-mdicon "nf-md-lightbulb_outline")
          "✦"))
  (dolist (entry '(((c-ts-mode c++-ts-mode c-or-c++-ts-mode)
                    . ("clangd" "--background-index" "--clang-tidy"))
                   (nix-ts-mode . ("nixd"))
                   (python-ts-mode . ("basedpyright-langserver" "--stdio"))
                   (html-ts-mode . ("htmx-lsp"))
                   (templ-ts-mode . ("templ" "lsp"))
                   (cmake-ts-mode . ("neocmakelsp" "stdio"))
                   (toml-ts-mode . ("taplo" "lsp" "stdio"))
                   (dockerfile-ts-mode . ("docker-langserver" "--stdio"))
                   ((org-mode text-mode) . ("harper-ls" "--stdio"))))
    (add-to-list 'eglot-server-programs entry)))

(use-package docker
  :commands docker
  :custom
  (docker-command "docker"))

(use-package git-modes
  :defer t)

(use-package git-timemachine
  :commands git-timemachine)

(use-package eldoc-box
  :commands eldoc-box-help-at-point
  :hook (eldoc-box-buffer . (lambda ()
                              (setq-local left-margin-width 1
                                          right-margin-width 1
                                          left-fringe-width 0
                                          right-fringe-width 0)))
  :config
  (setf (alist-get 'alpha-background eldoc-box-frame-parameters) deus-popup-alpha
        (alist-get 'left-fringe eldoc-box-frame-parameters) 0
        (alist-get 'right-fringe eldoc-box-frame-parameters) 0
        (alist-get 'child-frame-border-width eldoc-box-frame-parameters) 1
        (alist-get 'internal-border-width eldoc-box-frame-parameters) 1)
  (face-spec-set 'eldoc-box-body
                 `((t :background ,(modus-themes-get-color-value 'bg-dim)))
                 'face-override-spec)
  (face-spec-set 'eldoc-box-border
                 `((t :background ,(modus-themes-get-color-value 'border)))
                 'face-override-spec))

(defun deus-elisp-flymake-setup ()
  "Enable Flymake in Elisp without live `checkdoc' freezes on keystrokes.
`elisp-flymake-byte-compile' stays live and async; run `M-x checkdoc' on demand."
  (flymake-mode 1)
  (remove-hook 'flymake-diagnostic-functions #'elisp-flymake-checkdoc t))

(use-package flymake
  :hook (emacs-lisp-mode . deus-elisp-flymake-setup)
  :custom
  (flymake-fringe-indicator-position 'right-fringe)
  :config
  ;; Replace the default `!` / `!!` exclamation bitmaps with clean minimal bars
  ;; matching `deus-diff-hl-bar' in height-graded urgency.
  (define-fringe-bitmap 'deus-flymake-error-bar (make-vector 14 7) nil 3 'center)
  (define-fringe-bitmap 'deus-flymake-warning-bar (make-vector 10 7) nil 3 'center)
  (define-fringe-bitmap 'deus-flymake-note-bar (make-vector 6 3) nil 2 'center)
  (setq flymake-error-bitmap '(deus-flymake-error-bar flymake-error-fringe)
        flymake-warning-bitmap '(deus-flymake-warning-bar flymake-warning-fringe)
        flymake-note-bitmap '(deus-flymake-note-bar flymake-note-fringe)
        flymake-margin-indicators-string
        '((error "▎" compilation-error)
          (warning "▎" compilation-warning)
          (note "·" compilation-info))))

(use-package flyover
  :hook (flymake-mode . flyover-mode)
  :custom
  (flyover-checkers '(flymake))
  (flyover-base-height 1.0)
  (flyover-levels '(error warning info))
  (flyover-display-mode 'show-only-on-same-line)
  (flyover-cursor-debounce-interval 0.15)
  (flyover-line-position-offset 0)
  (flyover-show-at-eol t)
  (flyover-show-virtual-line nil)
  (flyover-border-style 'none)
  (flyover-show-icon t)
  (flyover-use-theme-colors t)
  (flyover-hide-checker-name nil)
  (flyover-show-error-id t)
  (flyover-wrap-messages t)
  (flyover-max-line-length 80)
  (flyover-hide-during-completion t))

(defun deus-rust-edition ()
  "Return the Rust edition from the nearest Cargo.toml, defaulting to \"2024\"."
  (or (when-let* ((dir (locate-dominating-file default-directory "Cargo.toml"))
                  (toml (expand-file-name "Cargo.toml" dir))
                  ((file-readable-p toml)))
        (with-temp-buffer
          (insert-file-contents toml)
          (when (re-search-forward "^edition[[:space:]]*=[[:space:]]*\"\\([0-9]+\\)\"" nil t)
            (match-string 1))))
      "2024"))

(use-package apheleia
  :defer 0.3
  :custom
  (apheleia-formatters-respect-fill-column t)
  :config
  (setf (alist-get 'python-ts-mode apheleia-mode-alist) 'ruff
        (alist-get 'go-ts-mode apheleia-mode-alist) 'gofumpt
        (alist-get 'templ-ts-mode apheleia-mode-alist) 'templ
        (alist-get 'nix-ts-mode apheleia-mode-alist) 'nixfmt
        (alist-get 'templ apheleia-formatters) '("templ" "fmt")
        (alist-get 'rustfmt apheleia-formatters)
        '("rustfmt" "--quiet" "--emit" "stdout" "--edition" (deus-rust-edition)
          "--config" (format "max_width=%d" fill-column))
        (alist-get 'nixfmt apheleia-formatters)
        '("nixfmt" (apheleia-formatters-fill-column "--width") "-")
        (alist-get 'taplo apheleia-formatters)
        '("taplo" "format" "--colors" "never"
          "-o" (format "column_width=%d" fill-column) "-"))
  (apheleia-global-mode 1))

(defvar-local deus-format-deferred nil)

(defun deus-defer-idle-format (&rest _)
  "Skip formatting a save made while idle in insert state, until insert ends."
  (when (and (current-idle-time) (bound-and-true-p meow-insert-mode))
    (setq deus-format-deferred t)))

(defun deus-format-deferred ()
  "Format and save the buffer if an idle save skipped formatting it."
  (when deus-format-deferred
    (setq deus-format-deferred nil)
    (apheleia-format-after-save)))

(advice-add 'apheleia-format-after-save :before-until #'deus-defer-idle-format)
(add-hook 'meow-insert-exit-hook #'deus-format-deferred)

(setq auto-save-visited-interval 5)
(auto-save-visited-mode 1)

(use-package ws-butler
  :defer 0.3
  :config
  (ws-butler-global-mode 1))

(use-package devdocs
  :commands (devdocs-lookup devdocs-install devdocs-delete)
  :custom
  (devdocs-data-dir (deus-state-file "devdocs/")))

(use-package treesit-fold
  :commands (treesit-fold-mode treesit-fold-toggle treesit-fold-open-all treesit-fold-close-all
             treesit-fold-close treesit-fold-open treesit-fold-open-recursively)
  :config
  (set-face-attribute 'treesit-fold-replacement-face nil :inherit 'shadow
                      :foreground 'unspecified :box nil))

(defun deus-treesit-fold-maybe ()
  "Turn on folding when this buffer is parsed by tree-sitter."
  (when (and (treesit-available-p) (treesit-parser-list))
    (treesit-fold-mode 1)))

(add-hook 'prog-mode-hook #'deus-treesit-fold-maybe 90)
(add-hook 'conf-mode-hook #'deus-treesit-fold-maybe 90)

(use-package outline
  :defer t
  :custom
  (outline-minor-mode-use-buttons 'in-margins)
  (outline-minor-mode-cycle t)
  (outline-minor-mode-cycle-filter (lambda () (not (meow-insert-mode-p))))
  :config
  (define-icon outline-open-in-margins nil
    '((symbol "▾" :face shadow) (text "v" :face shadow))
    "Fold arrow for an open section, matching Org headings."
    :version "31.1")
  (define-icon outline-close-in-margins nil
    '((symbol "▸" :face shadow) (text ">" :face shadow))
    "Fold arrow for a closed section, matching Org headings."
    :version "31.1"))

(defun deus-outline-maybe ()
  "Show fold arrows beside the definitions this buffer can outline."
  (when (and buffer-file-name
             (or (bound-and-true-p treesit-outline-predicate)
                 (derived-mode-p 'emacs-lisp-mode)))
    (outline-minor-mode 1)))

(add-hook 'prog-mode-hook #'deus-outline-maybe 95)

(defun deus-jinx-face (&rest _)
  "Mark misspellings with a quiet dotted underline."
  (when-let* (((facep 'jinx-misspelled))
              (color (face-foreground 'warning nil t))
              ((string-match-p "\\`#[[:xdigit:]]\\{6\\}\\'" color)))
    (set-face-attribute 'jinx-misspelled nil
                        :underline `(:style dots :color ,color))))

(use-package jinx
  :hook ((text-mode prog-mode conf-mode) . jinx-mode)
  :custom
  (jinx-languages "en_US deus")
  (jinx-include-faces '((prog-mode font-lock-comment-face font-lock-doc-face)
                        (conf-mode font-lock-comment-face)
                        (yaml-mode . conf-mode)
                        (yaml-ts-mode . conf-mode)
                        (toml-ts-mode . conf-mode)))
  :config
  (deus-jinx-face)
  (add-hook 'enable-theme-functions #'deus-jinx-face 90))

(use-package magit
  :commands (magit-status magit-dispatch magit-file-dispatch)
  :custom
  (magit-display-buffer-function #'magit-display-buffer-same-window-except-diff-v1)
  (magit-diff-refine-hunk t))

(use-package magit-todos
  :after magit
  :demand t
  :config
  (magit-todos-mode 1))

(use-package dape
  :commands (dape dape-breakpoint-toggle dape-breakpoint-remove-all dape-watch-dwim)
  :custom
  (dape-buffer-window-arrangement 'right)
  :config
  (dape-breakpoint-global-mode 1))

(defun deus-diff-hl-bitmap (_type _pos)
  "Draw every change as the same solid bar."
  'deus-diff-hl-bar)

(defun deus-diff-hl-colors (&rest _)
  "Color the git gutter bars from the theme, on the fringe's background."
  (pcase-dolist (`(,face . ,source) '((diff-hl-insert . success)
                                      (diff-hl-change . warning)
                                      (diff-hl-delete . error)))
    (set-face-attribute face nil
                        :foreground (or (face-foreground source nil t) 'unspecified)
                        :background 'unspecified
                        :inherit nil)))

(use-package diff-hl
  :defer 0.3
  :commands (diff-hl-next-hunk diff-hl-previous-hunk)
  :hook (magit-post-refresh . diff-hl-magit-post-refresh)
  :custom
  (diff-hl-fringe-bmp-function #'deus-diff-hl-bitmap)
  (diff-hl-draw-borders nil)
  :config
  (define-fringe-bitmap 'deus-diff-hl-bar [7] nil 3 '(center repeated))
  (deus-diff-hl-colors)
  (add-hook 'enable-theme-functions #'deus-diff-hl-colors 90)
  (require 'diff-hl-flydiff)
  (require 'diff-hl-margin)
  (setq diff-hl-margin-symbols-alist
        '((insert . "│") (delete . "▁") (change . "│") (unknown . "│") (ignored . "│")))
  (defun deus-diff-hl-sync (&optional frame)
    "Use margin indicators in TTY frames (which lack fringes) and fringes in GUI."
    (let* ((frame (if (framep frame) frame (selected-frame)))
           (tty (and (frame-live-p frame) (not (display-graphic-p frame)))))
      (unless (eq (not (null (bound-and-true-p diff-hl-margin-mode)))
                  (not (null tty)))
        (diff-hl-margin-mode (if tty 1 -1)))))
  (add-hook 'after-make-frame-functions #'deus-diff-hl-sync)
  (add-hook 'server-after-make-frame-hook #'deus-diff-hl-sync)
  (add-hook 'window-selection-change-functions #'deus-diff-hl-sync)
  (deus-diff-hl-sync)
  (global-diff-hl-mode 1)
  (diff-hl-flydiff-mode 1))

(use-package vundo
  :commands vundo
  :custom
  (vundo-glyph-alist vundo-unicode-symbols))

(use-package undo-fu-session
  :defer 0.3
  :custom
  (undo-fu-session-directory (deus-state-file "undo/"))
  (undo-fu-session-incompatible-files '("/COMMIT_EDITMSG\\'" "/git-rebase-todo\\'"))
  :config
  (undo-fu-session-global-mode 1))

(use-package envrc
  :defer 0.3
  :custom
  (envrc-show-summary-in-minibuffer nil)
  :config
  (envrc-global-mode 1))

(defun deus-project-environment-setup ()
  "Create and allow a direnv file that loads the project's flake shell."
  (interactive)
  (let* ((project (or (project-current) (user-error "Not in a project")))
         (default-directory (project-root project))
         (file (expand-file-name ".envrc")))
    (unless (file-exists-p "flake.nix")
      (user-error "This project has no flake.nix"))
    (if (file-exists-p file)
        (find-file file)
      (with-temp-file file (insert "use flake\n")))
    (envrc-allow)
    (envrc-reload)))

(defvar deus-project-compile-commands (make-hash-table :test #'equal)
  "The last compile command used in each project root.")

(defun deus-project-compile-guess (root)
  "Return a build command for the project at ROOT from its build files."
  (let ((has (lambda (file) (file-exists-p (expand-file-name file root)))))
    (cond ((funcall has "CMakeLists.txt")
           (if (funcall has "build/CMakeCache.txt")
               "cmake --build build -j11"
             "cmake -S . -B build && cmake --build build -j11"))
          ((funcall has "Cargo.toml") "cargo build")
          ;; `go build ./...' only checks the packages compile and keeps no binary;
          ;; build the main package at the root, after templ when the module uses it.
          ((funcall has "go.mod")
           (concat (and (with-temp-buffer
                          (insert-file-contents (expand-file-name "go.mod" root))
                          (search-forward "github.com/a-h/templ" nil t))
                        "templ generate && ")
                   (if (funcall has "main.go") "go build ." "go build ./...")))
          ((or (funcall has "Makefile") (funcall has "makefile") (funcall has "GNUmakefile"))
           "make -k -j11")
          ((funcall has "meson.build") "meson compile -C build")
          ((funcall has "package.json") "npm run build")
          ((funcall has "pyproject.toml") "python -m build")
          ((funcall has "flake.nix") "nix build")
          (t compile-command))))

(defun deus-project-compile ()
  "Compile the project, offering the last command used there or one fitting its build files."
  (interactive)
  (let* ((root (project-root (project-current t)))
         (compile-command (or (gethash root deus-project-compile-commands)
                              (deus-project-compile-guess root))))
    (call-interactively #'project-compile)
    (puthash root compile-command deus-project-compile-commands)))
