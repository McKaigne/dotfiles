;;; notes.el -*- lexical-binding: t -*-

(setq org-directory (directory-file-name nixmacs-org-directory))

(defun nixmacs-org-file (name)
  "Return the path of NAME inside the notes directory."
  (expand-file-name name org-directory))

(defvar nixmacs-gtd-file (nixmacs-org-file "gtd.org"))

(use-package org
  :defer t
  :custom
  (org-default-notes-file nixmacs-gtd-file)
  (org-agenda-files (list nixmacs-gtd-file))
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
   `(("i" "Inbox" entry (file+headline ,nixmacs-gtd-file "Inbox")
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

(defvar nixmacs-org-label-cache (make-hash-table :test #'equal))

(defface nixmacs-org-faded
  '((t :inherit shadow))
  "Face for secondary text in notes: the title, meta lines and dates.")

(defface nixmacs-org-note-link
  '((t :inherit link))
  "Face for links to other notes.")

(defface nixmacs-org-web-link
  '((t :inherit (font-lock-type-face link)))
  "Face for links to web pages.")

(defun nixmacs-mix-colors (color base amount)
  "Mix hex COLOR into hex BASE by AMOUNT, from 0 to 1."
  (let ((rgb (and (stringp color) (color-values-from-color-spec color)))
        (under (and (stringp base) (color-values-from-color-spec base))))
    (if (and rgb under)
        (apply #'format "#%02x%02x%02x"
               (cl-mapcar (lambda (a b) (round (/ (+ (* amount a) (* (- 1 amount) b)) 257.0)))
                          rgb under))
      color)))

(defun nixmacs-org-faded-color ()
  "Return the theme's text color faded halfway into the background."
  (nixmacs-mix-colors (face-foreground 'default nil t)
                      (face-background 'default nil t) 0.5))

(defun nixmacs-org-faces (&rest _)
  "Give notes one size, weight for structure and a faded color for the rest."
  (when (featurep 'org)
    (clrhash nixmacs-org-label-cache)
    (set-face-attribute 'nixmacs-org-faded nil :inherit nil
                        :foreground (nixmacs-org-faded-color))
    (set-face-attribute 'variable-pitch nil :family nixmacs-ui-font)
    (dotimes (level 8)
      (set-face-attribute (intern (format "org-level-%d" (1+ level))) nil
                          :inherit 'default :family nixmacs-ui-font :height 1.0
                          :weight 'semibold :foreground 'unspecified))
    (set-face-attribute 'org-document-title nil :inherit 'nixmacs-org-faded
                        :family nixmacs-ui-font :foreground 'unspecified
                        :height 1.0 :weight 'normal)
    (set-face-attribute 'org-document-info nil :inherit 'nixmacs-org-faded
                        :foreground 'unspecified :height 1.0)
    (set-face-attribute 'org-ellipsis nil :inherit 'nixmacs-org-faded :foreground 'unspecified
                        :underline nil :weight 'normal)
    (dolist (face '(org-meta-line org-drawer org-special-keyword org-property-value
                    org-block-begin-line org-block-end-line org-date org-checkbox
                    org-checkbox-statistics-todo org-checkbox-statistics-done))
      (set-face-attribute face nil :inherit 'nixmacs-org-faded :foreground 'unspecified
                          :background 'unspecified :slant 'normal :height 0.9))
    (set-face-attribute 'org-headline-done nil :inherit 'nixmacs-org-faded
                        :foreground 'unspecified :strike-through nil)
    (set-face-attribute 'org-quote nil :slant 'italic :inherit 'org-block)
    (set-face-attribute 'org-agenda-structure nil :family nixmacs-ui-font
                        :height 1.0 :weight 'semibold)
    (set-face-attribute 'org-agenda-date-today nil :height 1.0 :weight 'semibold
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
        org-highlight-latex-and-related '(native)
        org-blank-before-new-entry '((heading . t) (plain-list-item . auto)))
  (org-link-set-parameters "id" :face 'nixmacs-org-note-link)
  (dolist (type '("http" "https"))
    (org-link-set-parameters type :face 'nixmacs-org-web-link))
  (nixmacs-org-faces))

(defun nixmacs-org-label (text color &optional filled)
  "Return a rounded label showing TEXT in COLOR, FILLED or outlined."
  (let ((key (list text color filled)))
    (or (gethash key nixmacs-org-label-cache)
        (puthash key
                 (let ((page (face-background 'default nil t)))
                   (svg-lib-tag text nil
                                :font-family nixmacs-font :font-weight 500
                                :foreground (if filled page color)
                                :background (if filled color page)
                                :stroke (if filled 0 1) :radius 4
                                :padding 1 :margin 0))
                 nixmacs-org-label-cache))))

(defun nixmacs-org-keyword-label (keyword)
  "Return the label for todo KEYWORD."
  (let ((text (face-foreground 'default nil t))
        (accent (face-foreground 'font-lock-function-name-face nil t)))
    (pcase keyword
      ("NEXT" (nixmacs-org-label keyword text t))
      ("TODO" (nixmacs-org-label keyword accent t))
      ("WAIT" (nixmacs-org-label keyword accent))
      (_ (nixmacs-org-label keyword (nixmacs-org-faded-color))))))

(defun nixmacs-org-priority-label (priority)
  "Return the label for PRIORITY, a character from A to C."
  (pcase priority
    (?A (nixmacs-org-label "A" (face-foreground 'error nil t) t))
    (?B (nixmacs-org-label "B" (face-foreground 'font-lock-function-name-face nil t)))
    (_ (nixmacs-org-label (string priority) (nixmacs-org-faded-color)))))

(defun nixmacs-org-tag-labels (start end)
  "Show the tags between START and END as labels and return their pixel width."
  (let ((color (nixmacs-mix-colors (face-foreground 'default nil t)
                                   (face-background 'default nil t) 0.7))
        (width 0))
    (save-excursion
      (goto-char start)
      (while (re-search-forward ":\\([^:\n]+\\)" (1- end) t)
        (let ((image (nixmacs-org-label (match-string 1) color)))
          (put-text-property (match-beginning 0) (match-beginning 1) 'display
                             '(space :width 0.5))
          (put-text-property (match-beginning 1) (match-end 1) 'display image)
          (setq width (+ width (car (image-size image t)) (/ (frame-char-width) 2))))))
    (put-text-property (1- end) end 'display "")
    width))

(defun nixmacs-org-labels (limit)
  "Draw todo keywords, priorities and tags up to LIMIT as rounded labels."
  (while (re-search-forward "^\\(?:\\*+ \\|#\\+filetags:[ \t]*\\)" limit t)
    (let ((heading (eq (char-after (line-beginning-position)) ?*))
          (eol (line-end-position)))
      (when heading
        (when (and org-todo-regexp (looking-at (concat org-todo-regexp " ")))
          (put-text-property (match-beginning 1) (match-end 1) 'display
                             (nixmacs-org-keyword-label (match-string 1)))
          (goto-char (match-end 0)))
        (when (looking-at "\\[#\\([A-Z]\\)\\] ")
          (put-text-property (match-beginning 0) (1- (match-end 0)) 'display
                             (nixmacs-org-priority-label (string-to-char (match-string 1))))))
      (when (re-search-forward "\\([ \t]*\\)\\(:\\(?:[[:alnum:]_@#%]+:\\)+\\)[ \t]*$" eol t)
        (let ((space (match-beginning 1))
              (space-end (match-end 1))
              (width (nixmacs-org-tag-labels (match-beginning 2) (match-end 2))))
          (when (and heading (< space space-end))
            (put-text-property space space-end 'display
                               `(space :align-to (- right (,(+ width (* 3 (frame-char-width))))))))))
      (goto-char eol)))
  nil)

(defun nixmacs-org-setup-buffer ()
  "Set up an Org buffer for reading and writing prose."
  (setq-local line-spacing 0.25)
  (require 'svg-lib)
  (add-to-list (make-local-variable 'font-lock-extra-managed-props) 'display)
  (font-lock-add-keywords nil '((nixmacs-org-labels)) t))

(add-hook 'org-mode-hook #'nixmacs-org-setup-buffer)

(defun nixmacs-agenda-labels ()
  "Draw the agenda's todo keywords as rounded labels."
  (require 'svg-lib)
  (let ((inhibit-read-only t)
        (keywords (regexp-opt org-todo-keywords-for-agenda 'words)))
    (save-excursion
      (goto-char (point-min))
      (while (let ((case-fold-search nil)) (re-search-forward keywords nil t))
        (when (get-text-property (match-beginning 0) 'todo-state)
          (put-text-property (match-beginning 0) (match-end 0) 'display
                             (nixmacs-org-keyword-label (match-string 0))))))))

(add-hook 'org-agenda-finalize-hook #'nixmacs-agenda-labels)

(use-package org-modern
  :after org
  :demand t
  :custom
  (org-modern-star 'fold)
  (org-modern-fold-stars '(("▸" . "▾")))
  (org-modern-hide-stars 'leading)
  (org-modern-list '((?- . "•") (?+ . "◦") (?* . "▪")))
  (org-modern-checkbox '((?X . "✔") (?- . "◐") (?\s . "○")))
  (org-modern-block-fringe 2)
  (org-modern-keyword '(("title" . "") ("filetags" . "") (t . t)))
  (org-modern-horizontal-rule (make-string 48 ?─))
  (org-modern-progress 10)
  (org-modern-table-vertical 1)
  (org-modern-todo nil)
  (org-modern-priority nil)
  (org-modern-tag nil)
  (org-modern-timestamp nil)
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
  (org-tidy-properties-style 'invisible)
  (org-tidy-general-drawer-flag nil))

(use-package mixed-pitch
  :hook (org-mode . mixed-pitch-mode)
  :config
  (dolist (face '(org-date org-special-keyword org-property-value org-drawer))
    (add-to-list 'mixed-pitch-fixed-pitch-faces face)))

(use-package olivetti
  :hook (org-mode . olivetti-mode)
  :custom
  (olivetti-body-width 90)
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
  (set-face-attribute 'org-super-agenda-header nil :inherit 'org-level-1)
  (org-super-agenda-mode 1))

(defvar nixmacs-agenda-inbox-block
  '(tags "LEVEL=2+CATEGORY=\"inbox\""
         ((org-agenda-overriding-header "Inbox · SPC n p sorts it"))))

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

(defun nixmacs-roam-template (key type &optional body)
  "Return an org-roam capture template for notes of TYPE under KEY."
  `(,key ,type plain ,(concat (or body "") "%?")
         :target (file+head "${slug}.org"
                            ,(format "#+title: ${title}\n#+filetags: :%s:\n\n" type))
         :unnarrowed t))

(use-package org-roam
  :after org
  :demand t
  :custom
  (org-roam-directory (nixmacs-org-file "notes/"))
  (org-roam-db-location (nixmacs-state-file "org-roam.db"))
  (org-roam-extract-new-file-path "${slug}.org")
  (org-roam-node-display-template
   (concat "${title:*} " (propertize "${tags:30}" 'face 'shadow)))
  (org-roam-capture-templates
   (list (nixmacs-roam-template "p" "permanent")
         (nixmacs-roam-template "l" "literature" "source: ")
         (nixmacs-roam-template "h" "hub")))
  :config
  (add-to-list 'display-buffer-alist
               '("\\`\\*org-roam\\*\\'"
                 (display-buffer-in-side-window)
                 (side . right)
                 (slot . 0)
                 (window-width . 0.3)))
  (org-roam-db-autosync-mode 1))

(use-package consult-org-roam
  :after org-roam
  :demand t
  :config
  (consult-org-roam-mode 1))

(use-package org-roam-ui
  :defer t
  :custom
  (org-roam-ui-open-on-start t))

(defun nixmacs-capture ()
  "Capture a thought or task into the inbox."
  (interactive)
  (org-capture nil "i"))

(defun nixmacs-agenda ()
  "Show today's agenda, next actions and the inbox."
  (interactive)
  (org-agenda nil "d"))

(defun nixmacs-weekly-review ()
  "Show the week in review."
  (interactive)
  (org-agenda nil "w"))

(defun nixmacs-inbox-item-p ()
  "Return non-nil when point is on an item under the GTD inbox heading."
  (and buffer-file-name
       (file-equal-p buffer-file-name nixmacs-gtd-file)
       (not (org-before-first-heading-p))
       (save-excursion
         (org-back-to-heading t)
         (and (> (org-outline-level) 1)
              (equal (org-get-category) "inbox")))))

(defun nixmacs-goto-first-inbox-item ()
  "Move to the first inbox item and return non-nil if there is one."
  (let ((inbox (org-find-exact-headline-in-buffer "Inbox")))
    (when inbox
      (goto-char inbox)
      (org-goto-first-child))))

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
    (?n (org-set-tags
         (pcase (read-char-choice "[p]ermanent  [l]iterature  [h]ub " '(?p ?l ?h))
           (?p "permanent") (?l "literature") (?h "hub")))
        (org-id-get-create)
        (org-roam-extract-subtree))
    (?d (org-cut-subtree))))

(defun nixmacs-process-item ()
  "Turn the inbox item at point into a task or a note, or delete it."
  (interactive)
  (let ((marker (and (derived-mode-p 'org-agenda-mode) (org-get-at-bol 'org-hd-marker))))
    (when marker
      (pop-to-buffer-same-window (marker-buffer marker))
      (goto-char marker))
    (unless (nixmacs-inbox-item-p)
      (find-file nixmacs-gtd-file)
      (widen)
      (unless (nixmacs-goto-first-inbox-item)
        (goto-char (point-min))))
    (if (nixmacs-inbox-item-p)
        (nixmacs-process-heading)
      (message "Inbox is empty"))))

(defun nixmacs-notes-search ()
  "Search the notes directory."
  (interactive)
  (consult-ripgrep org-directory))
