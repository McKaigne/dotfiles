;;; writing.el -*- lexical-binding: t -*-

(custom-set-faces
 `(variable-pitch ((t :family ,nixmacs-prose-font :height 1.0)))
 `(fixed-pitch ((t :family ,nixmacs-font :height 1.0))))

(defun nixmacs-prose-setup ()
  "Show Org as prose: wrapped lines in a centered column of proportional text."
  (setq-local olivetti-body-width 72)
  (visual-line-mode 1)
  (olivetti-mode 1)
  (mixed-pitch-mode 1))

(add-hook 'org-mode-hook #'visual-line-mode)

(use-package mixed-pitch
  :commands mixed-pitch-mode
  :custom
  (mixed-pitch-set-height nil))

(defvar-local nixmacs-word-count nil)
(defvar-local nixmacs-word-key nil)
(defvar-local nixmacs-word-start nil)
(defvar-local nixmacs-word-added 0)
(defvar nixmacs-word-goal nil)
(defvar nixmacs-word-session 0)
(defvar nixmacs-words-banked 0)
(defvar nixmacs-word-progress 0)

(defun nixmacs-session-words ()
  "Return the words added to Org buffers since the writing goal was set."
  (+ nixmacs-words-banked
     (seq-reduce (lambda (sum buffer)
                   (with-current-buffer buffer
                     (if (eql (car nixmacs-word-start) nixmacs-word-session)
                         (+ sum nixmacs-word-added)
                       sum)))
                 (buffer-list) 0)))

(defun nixmacs-count-words (&optional force)
  "Recount the current Org buffer's words when its text or narrowing changed.
With FORCE, recount anyway."
  (when (derived-mode-p 'org-mode)
    (let ((key (list (buffer-modified-tick) (point-min) (point-max))))
      (when (or force (not (equal key nixmacs-word-key)))
        (let ((total (save-restriction (widen) (count-words (point-min) (point-max)))))
          (unless (eql (car nixmacs-word-start) nixmacs-word-session)
            (setq nixmacs-word-start (cons nixmacs-word-session total)))
          (setq nixmacs-word-key key
                nixmacs-word-count (count-words (point-min) (point-max))
                nixmacs-word-added (- total (cdr nixmacs-word-start))
                nixmacs-word-progress (nixmacs-session-words)))
        (force-mode-line-update)))))

(defun nixmacs-bank-words ()
  "Keep a killed Org buffer's words in the session total."
  (when (and (derived-mode-p 'org-mode)
             (eql (car nixmacs-word-start) nixmacs-word-session))
    (cl-incf nixmacs-words-banked nixmacs-word-added)))

(run-with-idle-timer 0.3 t #'nixmacs-count-words)
(add-hook 'kill-buffer-hook #'nixmacs-bank-words)

(defun nixmacs-writing-goal (words)
  "Start a writing session that aims to add WORDS words; 0 ends it."
  (interactive (list (read-number "Words to write this session (0 to stop): "
                                  (or nixmacs-word-goal 1000))))
  (setq nixmacs-word-goal (and (> words 0) words)
        nixmacs-word-session (1+ nixmacs-word-session)
        nixmacs-words-banked 0
        nixmacs-word-progress 0)
  (nixmacs-count-words t))

(defun nixmacs-modeline-words ()
  "Return the word count of the visible text and the session goal's progress."
  (if (not nixmacs-word-count)
      ""
    (concat
     (propertize (format "%d words  " nixmacs-word-count)
                 'face (nano-modeline-face 'secondary))
     (when nixmacs-word-goal
       (propertize (format "%+d/%d  " nixmacs-word-progress nixmacs-word-goal)
                   'face (if (>= nixmacs-word-progress nixmacs-word-goal)
                             'nixmacs-salient
                           (nano-modeline-face 'secondary)))))))

(use-package focus
  :commands focus-mode)

(use-package typo
  :commands typo-mode)

(define-minor-mode nixmacs-writing-mode
  "Write prose: dim all but the current paragraph, keep the cursor line
centered, type curly quotes and dashes, color dialogue and run the prose checks."
  :lighter nil
  (let ((arg (if nixmacs-writing-mode 1 -1)))
    (focus-mode arg)
    (typo-mode arg)
    (nixmacs-dialogue-mode arg)
    (nixmacs-prose-check-mode arg))
  (if nixmacs-writing-mode
      (setq-local scroll-margin 9999
                  maximum-scroll-margin 0.5)
    (kill-local-variable 'scroll-margin)
    (kill-local-variable 'maximum-scroll-margin)))

(use-package binder
  :commands (binder-mode binder-cd binder-add-file binder-next binder-previous
             binder-toggle-sidebar binder-toggle-notes binder-read
             binder-ensure-in-project)
  :custom
  (binder-default-file-extension "org")
  (binder-sidebar-hide-file-extensions t))

(defun nixmacs-novel-root ()
  "Return the Binder project directory holding this buffer's file, or nil."
  (and buffer-file-name
       (locate-dominating-file buffer-file-name ".binder.el")))

(defun nixmacs-novel-setup ()
  "Turn on Binder and writing mode in a novel's files."
  (when-let* ((root (nixmacs-novel-root)))
    (binder-mode 1)
    (nixmacs-prose-setup)
    (unless binder-project-directory
      (binder-cd root))
    (nixmacs-writing-mode 1)))

(add-hook 'org-mode-hook #'nixmacs-novel-setup)

(defun nixmacs-novel-compile ()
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
