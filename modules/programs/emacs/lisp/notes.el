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

(defface nixmacs-org-faded
  '((t :inherit nixmacs-faded :weight light))
  "Face for secondary text in notes, as NANO's faded face.")

(defface nixmacs-org-salient
  '((t :inherit nixmacs-salient :weight light))
  "Face for accented text in notes, as NANO's salient face.")

(defface nixmacs-org-strong
  '((t :inherit nixmacs-strong :weight medium))
  "Face for headings in notes, as NANO's strong face.")

(defconst nixmacs-org-face-roles
  '((nixmacs-org-faded
     org-archived org-block-begin-line org-block-end-line
     org-checkbox-statistics-done org-checkbox-statistics-todo org-clock-overlay
     org-code org-column org-column-title org-date org-date-selected org-default
     org-document-info org-document-info-keyword org-drawer
     org-ellipsis org-footnote org-formula org-headline-done org-latex-and-related
     org-list-dt org-macro org-meta-line org-mode-line-clock org-mode-line-clock-overrun
     org-priority org-property-value org-quote org-scheduled org-scheduled-previously
     org-sexp-date org-special-keyword org-table org-tag-group org-target org-time-grid
     org-verse org-agenda-clocking org-agenda-column-dateline org-agenda-date-weekend
     org-agenda-diary org-agenda-dimmed-todo-face org-agenda-done
     org-agenda-filter-category org-agenda-filter-effort org-agenda-filter-regexp
     org-agenda-filter-tags org-agenda-restriction-lock)
    (nixmacs-org-strong org-agenda-current-time org-agenda-structure)
    (nixmacs-org-salient org-link org-todo org-agenda-calendar-sexp org-agenda-date)
    (nixmacs-popout org-tag org-verbatim org-warning)
    (default org-done org-upcoming-deadline org-agenda-calendar-event)
    (hl-line org-block)
    ((nixmacs-org-salient nixmacs-org-strong) org-scheduled-today org-agenda-date-today))
  "Org and agenda faces with the NANO role each one inherits.")

(defun nixmacs-org-faces (&rest _)
  "Derive Org and agenda faces from the NANO roles, as NANO Emacs does."
  (pcase-dolist (`(,role . ,faces) nixmacs-org-face-roles)
    (dolist (face faces)
      (nixmacs-reset-face face role)))
  (dolist (face '(org-block org-block-begin-line org-block-end-line))
    (nixmacs-set-face face :extend t)))

(add-hook 'enable-theme-functions #'nixmacs-org-faces 95)

(with-eval-after-load 'org
  (setq org-startup-with-inline-images t
        org-image-actual-width '(560)
        org-hide-emphasis-markers t
        org-pretty-entities t
        org-pretty-entities-include-sub-superscripts nil
        org-use-sub-superscripts '{}
        org-tags-column 0
        org-auto-align-tags nil
        org-fontify-done-headline t
        org-fontify-todo-headline nil
        org-fontify-quote-and-verse-blocks t
        org-fontify-whole-heading-line nil
        org-src-fontify-natively t
        org-highlight-latex-and-related '(native)
        org-blank-before-new-entry '((heading . t) (plain-list-item . auto)))
  (nixmacs-org-faces))

(with-eval-after-load 'org-agenda
  (nixmacs-org-faces))

(defun nixmacs-org-setup-buffer ()
  "Keep tables and progress cookies tidy when saving an Org buffer."
  (setq-local line-spacing 0.1)
  (visual-wrap-prefix-mode 1)
  (add-hook 'before-save-hook #'nixmacs-org-format-buffer nil t))

(defun nixmacs-org-format-buffer ()
  "Realign every table and recount progress cookies in this buffer."
  (save-excursion
    (org-table-map-tables #'org-table-align t)
    (org-update-statistics-cookies 'all)))

(add-hook 'org-mode-hook #'nixmacs-org-setup-buffer)

(use-package org-modern
  :hook ((org-mode . org-modern-mode)
         (org-agenda-finalize . org-modern-agenda))
  :custom
  (org-modern-star 'fold)
  (org-modern-fold-stars
   '(("◉" . "◯")
     ("│" . "└")
     (" │" . " └")
     (" │" . " └")))
  (org-modern-hide-stars "  ")
  (org-modern-todo nil)
  (org-modern-tag nil)
  (org-modern-priority nil)
  (org-modern-timestamp nil)
  (org-modern-progress nil)
  (org-modern-table t)
  (org-modern-table-vertical 1)
  (org-modern-block-name '((t "" "")))
  (org-modern-block-fringe nil)
  (org-modern-keyword t)
  (org-modern-checkbox nil)
  (org-modern-list '((?- . "•") (?+ . "◦") (?* . "▹"))))

(defun nixmacs-org-heading-faces (&rest _)
  "Keep Org titles and headings in fixed-pitch monospace with subtle level scaling."
  (let ((text (nixmacs-hex-color (face-foreground 'default nil t) 'fg-main))
        (faded (nixmacs-faded-color)))
    (when (and (stringp text) (string-prefix-p "#" text))
      (pcase-dolist (`(,face . ,spec)
                     `((org-document-title :weight bold :height 1.5)
                       (org-level-1 :weight bold :height 1.2)
                       (org-level-2 :weight bold :height 1.2)
                       (org-level-3 :weight semibold :height 1.2)
                       (org-level-4 :weight semibold :height 1.2)
                       (org-level-5 :weight normal :height 1.2)
                       (org-level-6 :weight normal :height 1.2)
                       (org-level-7 :weight normal :height 1.2)
                       (org-level-8 :weight normal :height 1.2)))
        (face-spec-set face `((t :inherit fixed-pitch ,@spec :foreground ,text
                                 :background unspecified :slant normal
                                 :overline nil :underline nil :box nil))
                       'face-override-spec))
      (when (and (stringp faded) (string-prefix-p "#" faded))
        (face-spec-set 'org-ellipsis
                       `((t :inherit nil :foreground ,faded :underline nil))
                       'face-override-spec))
      (face-spec-set 'olivetti-fringe
                     `((t :background ,(or (modus-themes-get-color-value 'bg-main)
                                           (face-background 'default nil t))))
                     'face-override-spec))))

(add-hook 'enable-theme-functions #'nixmacs-org-heading-faces 96)
(with-eval-after-load 'org
  (nixmacs-org-heading-faces)
  (setq org-hidden-keywords '(title author date)
        org-ellipsis "..."
        org-startup-indented nil
        org-hide-leading-stars nil
        org-adapt-indentation nil)
  (add-hook 'org-tab-first-hook #'nixmacs-org-cycle-only-current-subtree))

(defun nixmacs-org-cycle-only-current-subtree (&optional arg)
  "Toggle the local fold at point without cycling recursively deeper.
Use `S-TAB' for global cycling."
  (interactive "P")
  (unless (or (eq this-command 'org-shifttab)
              (and (bound-and-true-p org-cdlatex-mode)
                   (or (org-inside-LaTeX-fragment-p)
                       (org-inside-latex-macro-p))))
    (save-excursion
      (org-beginning-of-line)
      (let (invisible-p)
        (when (and (org-at-heading-p)
                   (or org-cycle-open-archived-trees
                       (not (member org-archive-tag (org-get-tags))))
                   (or (not arg)
                       (setq invisible-p
                             (memq (get-char-property (line-end-position) 'invisible)
                                   '(outline org-fold-outline)))))
          (unless invisible-p
            (setq org-cycle-subtree-status 'subtree))
          (org-cycle-internal-local)
          t)))))

(defun nixmacs-org-dwim-at-point ()
  "Act on the Org element at point, as Doom's RET does in normal state."
  (interactive)
  (let* ((context (org-element-context))
         (type (org-element-type context)))
    (while (and context (memq type '(verbatim code bold italic underline strike-through
                                     subscript superscript)))
      (setq context (org-element-parent context)
            type (org-element-type context)))
    (pcase type
      ((or 'headline 'inlinetask)
       (if (eq (org-element-property :todo-type context) 'done)
           (org-todo 'none)
         (org-todo (if (org-element-property :todo-type context) 'done 'todo))))
      ('link (org-open-at-point))
      ('footnote-reference (org-footnote-goto-definition (org-element-property :label context)))
      ('footnote-definition (org-footnote-goto-previous-reference
                             (org-element-property :label context)))
      ('timestamp (org-follow-timestamp-link))
      ('clock (org-clock-update-time-maybe))
      ((or 'table 'table-row 'table-cell)
       (if (org-at-TBLFM-p) (org-table-calc-current-TBLFM) (org-table-align)))
      ((or 'src-block 'inline-src-block 'babel-call 'inline-babel-call)
       (org-babel-execute-src-block))
      ('statistics-cookie (org-update-statistics-cookies nil))
      ((or 'item 'plain-list)
       (let ((item (if (eq type 'item) context (org-element-lineage context '(item) t))))
         (if (and item (org-element-property :checkbox item))
             (save-excursion
               (goto-char (org-element-property :begin item))
               (org-toggle-checkbox))
           (org-return))))
      ((or 'paragraph 'keyword)
       (let ((item (org-element-lineage context '(item))))
         (if (and item (org-element-property :checkbox item))
             (save-excursion
               (goto-char (org-element-property :begin item))
               (org-toggle-checkbox))
           (org-return))))
      (_ (org-return)))))

(defun nixmacs-org-return ()
  "Act on the element at point in normal state; insert a newline otherwise."
  (interactive)
  (if (bound-and-true-p meow-normal-mode)
      (nixmacs-org-dwim-at-point)
    (org-return)))

(with-eval-after-load 'org
  (keymap-set org-mode-map "RET" #'nixmacs-org-return))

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

(use-package org-roam-dailies
  :after org-roam
  :commands (org-roam-dailies-goto-today org-roam-dailies-goto-date)
  :custom
  (org-roam-dailies-directory "daily/")
  :config
  (make-directory (expand-file-name org-roam-dailies-directory org-roam-directory) t))

(use-package consult-org-roam
  :after org-roam
  :demand t
  :init
  (defvar org-roam-buffer-open-buffer-list nil)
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

(defvar nano-agenda-busy-foregrounds (make-list 10 nil)
  "Busy levels shown in the calendar; nano-agenda 0.3 reads but never defines it.")

(defun nixmacs-nano-agenda-palette ()
  "Return ten Modus shades from the dim background to blue, for busy days."
  (let ((from (modus-themes-get-color-value 'bg-dim))
        (to (modus-themes-get-color-value 'bg-blue-intense)))
    (mapcar (lambda (step)
              (apply #'color-rgb-to-hex
                     (append (cl-mapcar (lambda (a b) (+ a (* (/ step 9.0) (- b a))))
                                        (color-name-to-rgb from) (color-name-to-rgb to))
                             '(2))))
            (number-sequence 0 9))))

(use-package nano-agenda
  :commands nano-agenda
  :config
  (setf (alist-get 'modus nano-agenda-palettes) (nixmacs-nano-agenda-palette))
  (setq nano-agenda-palette 'modus)
  (pcase-dolist (`(,face . ,role)
                 '((nano-agenda-time . nixmacs-faded) (nano-agenda-weekend . nixmacs-faded)
                   (nano-agenda-holidays . nixmacs-faded) (nano-agenda-outday . nixmacs-faded)
                   (nano-agenda-day-name . nixmacs-faded) (nano-agenda-button . nixmacs-faded)
                   (nano-agenda-current-day . nixmacs-strong)
                   (nano-agenda-month-name . nixmacs-strong)
                   (nano-agenda-mouse . nixmacs-subtle)))
    (set-face-attribute face nil :inherit role))
  (add-hook 'nano-agenda-mode-hook #'meow-motion-mode))
