;;; writing.el -*- lexical-binding: t -*-

(add-hook 'org-mode-hook #'visual-line-mode)

(defvar-local my-word-count nil)
(defvar-local my-word-key nil)
(defvar-local my-word-start nil)
(defvar-local my-word-added 0)
(defvar my-word-goal nil)
(defvar my-word-session 0)
(defvar my-words-banked 0)
(defvar my-word-progress 0)

(defun my-session-words ()
  "Return the words added to Org buffers since the writing goal was set."
  (+ my-words-banked
     (seq-reduce (lambda (sum buffer)
                   (with-current-buffer buffer
                     (if (eql (car my-word-start) my-word-session)
                         (+ sum my-word-added)
                       sum)))
                 (buffer-list) 0)))

(defun my-count-words (&optional force)
  "Recount the current Org buffer's words when its text or narrowing changed.
With FORCE, recount anyway."
  (when (derived-mode-p 'org-mode)
    (let ((key (list (buffer-modified-tick) (point-min) (point-max))))
      (when (or force (not (equal key my-word-key)))
        (let ((total (save-restriction (widen) (count-words (point-min) (point-max)))))
          (unless (eql (car my-word-start) my-word-session)
            (setq my-word-start (cons my-word-session total)))
          (setq my-word-key key
                my-word-count (count-words (point-min) (point-max))
                my-word-added (- total (cdr my-word-start))
                my-word-progress (my-session-words)))
        (force-mode-line-update)))))

(defun my-bank-words ()
  "Keep a killed Org buffer's words in the session total."
  (when (and (derived-mode-p 'org-mode)
             (eql (car my-word-start) my-word-session))
    (cl-incf my-words-banked my-word-added)))

(run-with-idle-timer 0.3 t #'my-count-words)
(add-hook 'kill-buffer-hook #'my-bank-words)

(defun my-writing-goal (words)
  "Start a writing session that aims to add WORDS words; 0 ends it."
  (interactive (list (read-number "Words to write this session (0 to stop): "
                                  (or my-word-goal 1000))))
  (setq my-word-goal (and (> words 0) words)
        my-word-session (1+ my-word-session)
        my-words-banked 0
        my-word-progress 0)
  (my-count-words t))

(defun my-modeline-words ()
  "Return the word count of the visible text and the session goal's progress."
  (if (not my-word-count)
      ""
    (concat
     (propertize (format "%d words  " my-word-count)
                 'face (nano-modeline-face 'secondary))
     (when my-word-goal
       (propertize (format "%+d/%d  " my-word-progress my-word-goal)
                   'face (if (>= my-word-progress my-word-goal)
                             'my-salient
                           (nano-modeline-face 'secondary)))))))

(use-package focus
  :commands focus-mode)

(use-package typo
  :commands typo-mode)

(use-package logos
  :bind (("C-x ]" . logos-forward-page-dwim)
         ("C-x [" . logos-backward-page-dwim))
  :custom
  (logos-outlines-are-pages t)
  (logos-outline-regexp-alist
   '((org-mode . "^\\*+ +")
     (markdown-mode . "^#+ +")
     (t . "^L")))
  (logos-hide-buffer-boundaries t)
  (logos-hide-fringe t)
  (logos-olivetti nil))

(define-minor-mode my-prose-lint-mode
  "Check prose with Harper (via Eglot + Flymake)."
  :lighter nil
  (if my-prose-lint-mode
      (progn
        (flymake-mode 1)
        (when buffer-file-name
          (eglot-ensure)))
    (when-let* ((server (and (fboundp 'eglot-current-server) (eglot-current-server))))
      (when (string-match-p "harper-ls" (mapconcat #'identity (process-command (jsonrpc--process server)) " "))
        (ignore-errors (eglot-shutdown server))))
    (flymake-mode -1)))

(define-minor-mode my-typewriter-mode
  "Keep the cursor line centered vertically while writing."
  :lighter nil
  (if my-typewriter-mode
      (setq-local scroll-margin 9999
                  maximum-scroll-margin 0.5)
    (kill-local-variable 'scroll-margin)
    (kill-local-variable 'maximum-scroll-margin)))

(define-minor-mode my-writing-mode
  "Write prose: dim all but the current paragraph, narrow cleanly with
Logos, type curly quotes and dashes, and check style with Harper."
  :lighter nil
  (let ((arg (if my-writing-mode 1 -1)))
    (focus-mode arg)
    (typo-mode arg)
    (logos-focus-mode arg)
    (my-prose-lint-mode arg)))

(use-package binder
  :commands (binder-mode binder-cd binder-add-file binder-next binder-previous
             binder-toggle-sidebar binder-toggle-notes binder-read
             binder-ensure-in-project)
  :custom
  (binder-default-file-extension "org")
  (binder-sidebar-hide-file-extensions t))

(defun my-novel-root ()
  "Return the Binder project directory holding this buffer's file, or nil."
  (and buffer-file-name
       (locate-dominating-file buffer-file-name ".binder.el")))

(defun my-novel-setup ()
  "Turn on Binder and writing mode in a novel's files."
  (when-let* ((root (my-novel-root)))
    (binder-mode 1)
    (unless binder-project-directory
      (binder-cd root))
    (my-writing-mode 1)))

(add-hook 'org-mode-hook #'my-novel-setup)

(defun my-novel-compile ()
  "Join the Binder's files, in order, into manuscript.org at the project root.
The file is rewritten each time; then the Org export menu opens on it."
  (interactive)
  (require 'binder)
  (binder-ensure-in-project)
  (let* ((root (file-name-as-directory binder-project-directory))
         (file (expand-file-name "manuscript.org" root)))
    (save-some-buffers t (lambda ()
                           (and buffer-file-name
                                (file-in-directory-p buffer-file-name root))))
    (with-temp-file file
      (insert "#+title: " (file-name-nondirectory (directory-file-name root)) "\n\n")
      (dolist (item (binder-read t))
        (let ((path (expand-file-name (car item) root)))
          (when (and (file-regular-p path) (not (file-equal-p path file)))
            (let ((start (point)))
              (insert-file-contents path)
              (goto-char start)
              (flush-lines "^#\\+title:" start (point-max))
              (goto-char (point-max))
              (unless (bolp) (insert "\n"))
              (insert "\n"))))))
    (when-let* ((buffer (find-buffer-visiting file)))
      (with-current-buffer buffer (revert-buffer t t)))
    (find-file file)
    (org-export-dispatch)))
