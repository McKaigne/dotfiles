;;; notes.el -*- lexical-binding: t -*-

(setq org-directory (directory-file-name nixmacs-org-directory))

(defun nixmacs-org-file (name)
  "Return the path of NAME inside the notes directory."
  (expand-file-name name org-directory))

(defvar nixmacs-inbox-file (nixmacs-org-file "inbox.org"))
(defvar nixmacs-gtd-file (nixmacs-org-file "gtd.org"))

(use-package org
  :defer t
  :custom
  (org-default-notes-file nixmacs-inbox-file)
  (org-agenda-files (list nixmacs-inbox-file nixmacs-gtd-file))
  (org-id-locations-file (nixmacs-state-file "org-id-locations"))
  (org-persist-directory (nixmacs-state-file "org-persist/"))
  (org-todo-keywords '((sequence "TODO(t)" "NEXT(n)" "WAIT(w@)" "|" "DONE(d!)" "CANCELLED(c@)")))
  (org-log-done 'time)
  (org-log-into-drawer t)
  (org-catch-invisible-edits 'show-and-error)
  (org-special-ctrl-a/e t)
  (org-insert-heading-respect-content t)
  (org-refile-targets `((,nixmacs-gtd-file :maxlevel . 2)))
  (org-refile-use-outline-path 'file)
  (org-outline-path-complete-in-steps nil)
  (org-tags-exclude-from-inheritance '("project"))
  (org-stuck-projects '("+project" ("NEXT" "WAIT") nil ""))
  (org-capture-templates
   `(("i" "Inbox" entry (file ,nixmacs-inbox-file)
      "* %?\n:PROPERTIES:\n:CREATED: %U\n:END:\n")))
  :config
  (org-babel-do-load-languages 'org-babel-load-languages
                               '((emacs-lisp . t) (python . t) (C . t) (shell . t)))
  (setq org-confirm-babel-evaluate #'nixmacs-org-confirm-babel-evaluate))

(defun nixmacs-org-confirm-babel-evaluate (_language _body)
  "Ask before running code blocks outside the notes directory."
  (not (and buffer-file-name
            (not (file-remote-p buffer-file-name))
            (file-in-directory-p (file-truename buffer-file-name)
                                 (file-truename org-directory)))))

(defvar nixmacs-org-heading-heights '(1.3 1.18 1.08 1.0 1.0 1.0 1.0 1.0))

(defun nixmacs-org-faces (&rest _)
  "Give headings, the title and meta lines their sizes and weights."
  (when (featurep 'org)
    (cl-loop for height in nixmacs-org-heading-heights
             for level from 1
             do (set-face-attribute (intern (format "org-level-%d" level)) nil
                                    :height height :weight 'bold))
    (set-face-attribute 'org-document-title nil :height 1.6 :weight 'heavy)
    (set-face-attribute 'org-document-info nil :height 1.1 :inherit 'shadow)
    (set-face-attribute 'org-ellipsis nil :inherit 'shadow :foreground 'unspecified
                        :underline nil :weight 'normal)
    (dolist (face '(org-meta-line org-drawer org-special-keyword org-property-value
                    org-block-begin-line org-block-end-line))
      (set-face-attribute face nil :inherit 'shadow :foreground 'unspecified
                          :background 'unspecified :slant 'normal :height 0.9))
    (set-face-attribute 'org-headline-done nil :inherit 'shadow
                        :foreground 'unspecified :strike-through nil)
    (set-face-attribute 'org-checkbox-statistics-todo nil :inherit 'shadow)
    (set-face-attribute 'org-quote nil :slant 'italic :inherit 'org-block)
    (set-face-attribute 'org-agenda-structure nil :height 1.18 :weight 'bold)
    (set-face-attribute 'org-agenda-date-today nil :height 1.08 :weight 'heavy
                        :slant 'normal)))

(add-hook 'enable-theme-functions #'nixmacs-org-faces 95)

(with-eval-after-load 'org
  (setq org-startup-indented nil
        org-startup-with-inline-images t
        org-image-actual-width '(560)
        org-hide-emphasis-markers t
        org-pretty-entities t
        org-pretty-entities-include-sub-superscripts nil
        org-use-sub-superscripts '{}
        org-ellipsis " …"
        org-tags-column 0
        org-auto-align-tags nil
        org-fontify-done-headline t
        org-fontify-todo-headline nil
        org-fontify-quote-and-verse-blocks t
        org-fontify-whole-heading-line nil
        org-src-fontify-natively t
        org-highlight-latex-and-related '(native))
  (nixmacs-org-faces))

(defun nixmacs-org-tag-space ()
  "Return properties that push the matched heading's tags to the right edge."
  (let* ((level (- (match-end 1) (match-beginning 1)))
         (height (or (nth (1- level) nixmacs-org-heading-heights) 1.0))
         (width (+ 2 (string-width org-ellipsis)
                   (* height (1+ (string-width (match-string 3)))))))
    `(face nil display (space :align-to (- right ,width)))))

(defun nixmacs-org-setup-buffer ()
  "Set up an Org buffer for reading and writing prose."
  (setq-local line-spacing 0.15)
  (font-lock-add-keywords
   nil
   `((,(concat "^\\(\\*+\\) .*?[^ ]\\( +\\)\\(:\\(?:" org-tag-re ":\\)+\\)[ \t]*$")
      (2 (nixmacs-org-tag-space) prepend)))
   t))

(add-hook 'org-mode-hook #'nixmacs-org-setup-buffer)

(use-package org-modern
  :after org
  :demand t
  :custom
  (org-modern-star 'fold)
  (org-modern-fold-stars '(("▸" . "▾") ("▹" . "▿")))
  (org-modern-hide-stars 'leading)
  (org-modern-list '((?- . "•") (?+ . "◦") (?* . "▪")))
  (org-modern-checkbox '((?X . "✔") (?- . "◐") (?\s . "○")))
  (org-modern-block-fringe 2)
  (org-modern-keyword '(("title" . "") (t . t)))
  (org-modern-horizontal-rule (make-string 48 ?─))
  (org-modern-label-border 0.25)
  (org-modern-progress 10)
  (org-modern-table-vertical 1)
  (org-modern-todo-faces
   '(("TODO" :inherit (nixmacs-label-todo org-modern-todo))
     ("NEXT" :inherit (nixmacs-label-next org-modern-todo))
     ("WAIT" :inherit (nixmacs-label-wait org-modern-todo))
     ("DONE" :inherit org-modern-done)
     ("CANCELLED" :inherit org-modern-done :strike-through t)))
  (org-modern-priority-faces
   '((?A :inherit (nixmacs-label-fix org-modern-priority))
     (?B :inherit (nixmacs-label-hack org-modern-priority))
     (?C :inherit (nixmacs-label-note org-modern-priority))))
  :config
  (global-org-modern-mode 1))

(use-package org-appear
  :hook (org-mode . org-appear-mode)
  :custom
  (org-appear-autolinks t)
  (org-appear-autoemphasis t)
  (org-appear-autoentities t)
  (org-appear-inside-latex t))

(use-package org-tidy
  :hook (org-mode . org-tidy-mode)
  :custom
  (org-tidy-properties-inline-symbol "⋯")
  (org-tidy-general-drawer-flag nil))

(use-package olivetti
  :hook (org-mode . olivetti-mode)
  :custom
  (olivetti-body-width 84)
  (olivetti-minimum-body-width 60)
  (olivetti-recall-visual-line-mode-entry-state nil))

(with-eval-after-load 'org-agenda
  (setq org-agenda-tags-column 0
        org-agenda-block-separator ?─
        org-agenda-start-with-log-mode nil
        org-agenda-skip-scheduled-if-done t
        org-agenda-skip-deadline-if-done t
        org-agenda-include-deadlines t
        org-agenda-compact-blocks nil
        org-agenda-time-grid '((daily today require-timed)
                               (800 1000 1200 1400 1600 1800 2000)
                               " ┄┄┄┄┄ " "┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄")
        org-agenda-current-time-string "◀── now ─────────────────────────────"
        org-agenda-prefix-format '((agenda . "  %?-12t% s")
                                   (todo . "  %-10:c ")
                                   (tags . "  %-10:c ")
                                   (search . "  %-10:c "))
        org-agenda-scheduled-leaders '("" "%2d× ")
        org-agenda-deadline-leaders '("⚑ " "in %2dd " "%2dd ago ")))

(add-hook 'org-agenda-finalize-hook #'hl-line-mode)

(use-package org-super-agenda
  :after org-agenda
  :demand t
  :custom
  (org-super-agenda-header-separator "")
  (org-super-agenda-header-prefix "  ")
  (org-super-agenda-groups nil)
  :config
  (set-face-attribute 'org-super-agenda-header nil :inherit 'org-level-2)
  (org-super-agenda-mode 1))

(defvar nixmacs-agenda-inbox-block
  `(tags "LEVEL=1"
         ((org-agenda-files (list ,nixmacs-inbox-file))
          (org-agenda-overriding-header "Inbox · SPC n p sorts it"))))

(with-eval-after-load 'org-agenda
  (setq org-agenda-custom-commands
        `(("d" "Today"
           ((agenda "" ((org-agenda-span 'day)
                        (org-super-agenda-groups
                         '((:name "Today" :time-grid t :date today
                                  :scheduled today :deadline today)
                           (:name "Overdue" :scheduled past :deadline past)
                           (:name "Coming up" :anything t)))))
            (todo "NEXT" ((org-agenda-overriding-header "Next actions")
                          (org-super-agenda-groups '((:auto-parent t)))))
            (todo "WAIT" ((org-agenda-overriding-header "Waiting")))
            ,nixmacs-agenda-inbox-block
            (stuck "" ((org-agenda-overriding-header "Projects without a next action")))))
          ("w" "Week in review"
           ((agenda "" ((org-agenda-span 7)
                        (org-agenda-start-day "-6d")
                        (org-agenda-start-on-weekday nil)
                        (org-agenda-show-log 'only)
                        (org-agenda-log-mode-items '(closed))
                        (org-agenda-archives-mode t)
                        (org-agenda-overriding-header "Done this week")))
            ,nixmacs-agenda-inbox-block
            (stuck "" ((org-agenda-overriding-header "Projects without a next action")))
            (todo "WAIT" ((org-agenda-overriding-header "Waiting")))
            (tags "someday+LEVEL=2" ((org-agenda-overriding-header "Someday"))))))))

(defvar nixmacs-note-types '("fleeting" "literature" "atomic" "project" "draft" "journal"))

(use-package denote
  :defer t
  :custom
  (denote-directory (nixmacs-org-file "notes/"))
  (denote-known-keywords nixmacs-note-types)
  (denote-infer-keywords t)
  (denote-prompts '(title keywords))
  (denote-templates '((journal . "* Done today\n\n* Learned\n\n* Stuck on\n\n* Tomorrow\n")))
  :hook (denote-after-new-note . nixmacs-notes-add-uplink)
  :config
  (denote-rename-buffer-mode 1))

(use-package denote-journal
  :after denote
  :demand t
  :custom
  (denote-journal-directory nil)
  (denote-journal-title-format 'day-date-month-year))

(use-package denote-org
  :after denote
  :demand t)

(use-package consult-denote
  :after denote
  :demand t
  :config
  (consult-denote-mode 1))

(defun nixmacs-notes-add-uplink ()
  "Link the new note up to a parent note chosen from the vault."
  (unless (member "journal" (ensure-list (alist-get 'keywords denote-current-data)))
    (let ((parent (condition-case nil
                      (denote-file-prompt "\\.org\\'" "Parent note (up), empty for none" t t)
                    (quit nil))))
      (when (and parent (file-regular-p parent))
        (save-excursion
          (goto-char (point-min))
          (while (looking-at-p "#\\+") (forward-line 1))
          (forward-line 1)
          (insert "up: " (denote-format-link parent (denote-get-link-description parent)
                                             'org nil)
                  "\n")
          (unless (or (eobp) (looking-at-p "^$")) (insert "\n")))))))

(defun nixmacs-capture ()
  "Capture a thought or task into the inbox."
  (interactive)
  (org-capture nil "i"))

(defun nixmacs-agenda ()
  "Show today's agenda, next actions and the inbox."
  (interactive)
  (org-agenda nil "d"))

(defun nixmacs-daily-review ()
  "Open today's journal entry, a short daily review."
  (interactive)
  (denote-journal-new-or-existing-entry))

(defun nixmacs-weekly-review ()
  "Show the week in review beside the fleeting notes still to process."
  (interactive)
  (org-agenda nil "w")
  (let ((fleeting (save-window-excursion
                    (denote-sort-dired "_fleeting" 'identifier nil nil)
                    (current-buffer))))
    (unless (eq fleeting (current-buffer))
      (display-buffer fleeting))))

(defun nixmacs-process-heading ()
  "Ask what the inbox heading at point becomes, then file it."
  (org-back-to-heading t)
  (pcase (read-char-choice "Item: [t]ask  [n]ote  [d]elete " '(?t ?n ?d))
    (?t (require 'org-refile)
        (let ((state (or (org-get-todo-state)
                         (pcase (read-char-choice "[n]ext  [t]odo  [w]ait " '(?n ?t ?w))
                           (?n "NEXT") (?t "TODO") (?w "WAIT"))))
              (target (org-refile-get-location "Refile to")))
          (org-refile nil nil target)
          (save-window-excursion
            (save-excursion
              (org-refile-goto-last-stored)
              (unless (equal state (org-get-todo-state))
                (org-todo state))))))
    (?n (denote-org-extract-org-subtree))
    (?d (org-cut-subtree))))

(defun nixmacs-process-item ()
  "Turn the inbox item at point into a task or a note, or delete it."
  (interactive)
  (let ((marker (and (derived-mode-p 'org-agenda-mode) (org-get-at-bol 'org-hd-marker))))
    (when (and marker (file-equal-p (buffer-file-name (marker-buffer marker)) nixmacs-inbox-file))
      (pop-to-buffer-same-window (marker-buffer marker))
      (goto-char marker))
    (if (not (and buffer-file-name (file-equal-p buffer-file-name nixmacs-inbox-file)))
        (progn (find-file nixmacs-inbox-file)
               (goto-char (point-min))
               (if (re-search-forward org-heading-regexp nil t)
                   (beginning-of-line)
                 (message "Inbox is empty")))
      (when (org-before-first-heading-p)
        (goto-char (point-min))
        (re-search-forward org-heading-regexp nil t))
      (if (org-before-first-heading-p)
          (message "Inbox is empty")
        (nixmacs-process-heading)))))

(defun nixmacs-notes-search ()
  "Search the notes directory."
  (interactive)
  (consult-ripgrep org-directory))
