;;; notes.el -*- lexical-binding: t -*-

(setq org-directory (directory-file-name my-org-directory))

(defun my-org-file (name)
  "Return the path of NAME inside the notes directory."
  (expand-file-name name org-directory))

(defvar my-gtd-file (my-org-file "gtd.org"))

(use-package org
  :defer t
  :custom
  (org-default-notes-file my-gtd-file)
  (org-agenda-files (list my-gtd-file))
  (org-id-locations-file (my-state-file "org-id-locations"))
  (org-persist-directory (my-state-file "org-persist/"))
  (org-todo-keywords '((sequence "TODO(t)" "NEXT(n)" "WAIT(w@)" "|" "DONE(d!)" "CANCELLED(c@)")))
  (org-log-done 'time)
  (org-log-into-drawer t)
  (org-catch-invisible-edits 'show-and-error)
  (org-special-ctrl-a/e t)
  (org-insert-heading-respect-content t)
  (org-refile-targets `((,my-gtd-file :maxlevel . 2)))
  (org-refile-use-outline-path 'file)
  (org-outline-path-complete-in-steps nil)
  (org-tags-exclude-from-inheritance '("project"))
  (org-stuck-projects '("+project" ("NEXT" "WAIT") nil ""))
  (org-capture-templates
   `(("i" "Inbox" entry (file+headline ,my-gtd-file "Inbox")
      "* %?\n:PROPERTIES:\n:CREATED: %U\n:END:\n")))
  :config
  (org-babel-do-load-languages 'org-babel-load-languages
                               '((emacs-lisp . t) (python . t) (C . t) (shell . t)))
  (setq org-confirm-babel-evaluate #'my-org-confirm-babel-evaluate))

(defun my-org-confirm-babel-evaluate (_language _body)
  "Ask before running code blocks outside the notes directory."
  (not (and buffer-file-name
            (not (file-remote-p buffer-file-name))
            (file-in-directory-p (file-truename buffer-file-name)
                                 (file-truename org-directory)))))

(defface my-org-faded
  '((t :inherit my-faded :weight light))
  "Face for secondary text in notes, as NANO's faded face.")

(defface my-org-salient
  '((t :inherit my-salient :weight light))
  "Face for accented text in notes, as NANO's salient face.")

(defface my-org-strong
  '((t :inherit my-strong :weight medium))
  "Face for headings in notes, as NANO's strong face.")

(defconst my-org-face-roles
  '((my-org-faded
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
    (my-org-strong org-agenda-current-time org-agenda-structure)
    (my-org-salient org-link org-todo org-agenda-calendar-sexp org-agenda-date)
    (my-popout org-tag org-verbatim org-warning)
    (default org-done org-upcoming-deadline org-agenda-calendar-event)
    (hl-line org-block)
    ((my-org-salient my-org-strong) org-scheduled-today org-agenda-date-today))
  "Org and agenda faces with the NANO role each one inherits.")

(defun my-org-faces (&rest _)
  "Derive Org and agenda faces from the NANO roles, as NANO Emacs does."
  (pcase-dolist (`(,role . ,faces) my-org-face-roles)
    (dolist (face faces)
      (my-reset-face face role)))
  (dolist (face '(org-block org-block-begin-line org-block-end-line))
    (my-set-face face :extend t))
  (dolist (face '(org-block org-block-begin-line org-block-end-line
                  org-code org-verbatim org-table org-formula
                  org-checkbox org-checkbox-statistics-todo
                  org-checkbox-statistics-done org-meta-line
                  org-document-info-keyword org-special-keyword
                  org-property-value org-drawer org-date org-tag
                  org-indent org-hide org-modern-symbol))
    (my-set-face face :family my-font))
  (dolist (face '(org-code org-table))
    (my-set-face face :family my-font :weight 'regular
                   :foreground (if (eq face 'org-code)
                                   (or (modus-themes-get-color-value 'fg-alt)
                                       (my-hex-color (face-foreground 'default nil t) 'fg-main))
                                 (or (my-hex-color (face-foreground 'default nil t) 'fg-main)
                                     (modus-themes-get-color-value 'fg-main)))))
  (dolist (face '(org-document-title
                  org-level-1 org-level-2 org-level-3 org-level-4
                  org-level-5 org-level-6 org-level-7 org-level-8))
    (my-set-face face :family my-sans-font))
  (my-set-face 'org-agenda-structure :inherit 'my-strong :family my-font
                 :weight 'bold :height 1.12)
  (dolist (face '(org-agenda-date org-agenda-date-today))
    (my-set-face face :family my-font))
  (my-set-face 'org-super-agenda-header :inherit 'my-strong :family my-font
                 :weight 'semibold :height 1.0))

(add-hook 'enable-theme-functions #'my-org-faces 95)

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
        org-edit-src-content-indentation 0
        org-src-preserve-indentation t
        org-src-tab-acts-natively t
        org-src-window-setup 'current-window
        org-highlight-latex-and-related '(native)
        org-blank-before-new-entry '((heading . t) (plain-list-item . auto)))
  (my-org-faces))

(with-eval-after-load 'org-agenda
  (my-org-faces))

(with-eval-after-load 'org-modern
  (my-org-faces))

(defun my-org-setup-buffer ()
  "Keep tables and progress cookies tidy and use Sans prose in Org buffers."
  (variable-pitch-mode 1)
  (visual-wrap-prefix-mode 1)
  (add-hook 'before-save-hook #'my-org-format-buffer nil t))

(defun my-org-format-buffer ()
  "Realign every table and recount progress cookies in this buffer."
  (save-excursion
    (org-table-map-tables #'org-table-align t)
    (org-update-statistics-cookies 'all)))

(add-hook 'org-mode-hook #'my-org-setup-buffer)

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
  (org-modern-table nil)
  (org-modern-block-name t)
  (org-modern-block-fringe nil)
  (org-modern-keyword t)
  (org-modern-checkbox nil)
  (org-modern-list '((?- . "•") (?+ . "◦") (?* . "▹"))))

(defun my-valign-maybe ()
  "Enable `valign-mode' in Org buffers up to 50 KiB to avoid fold/scroll lag."
  (when (<= (buffer-size) (* 50 1024))
    (valign-mode 1)))

(use-package valign
  :commands valign-mode
  :hook (org-mode . my-valign-maybe)
  :custom
  (valign-fancy-bar t))

(defun my-org-heading-faces (&rest _)
  "Keep Org titles and headings in variable-pitch sans with progressive scaling."
  (let ((text (my-hex-color (face-foreground 'default nil t) 'fg-main))
        (faded (my-faded-color)))
    (when (and (stringp text) (string-prefix-p "#" text))
      (pcase-dolist (`(,face . ,spec)
                     `((org-document-title :weight bold :height 1.5)
                       (org-level-1 :weight bold :height 1.35)
                       (org-level-2 :weight bold :height 1.2)
                       (org-level-3 :weight semibold :height 1.1)
                       (org-level-4 :weight semibold :height 1.0)
                       (org-level-5 :weight normal :height 1.0)
                       (org-level-6 :weight normal :height 1.0)
                       (org-level-7 :weight normal :height 1.0)
                       (org-level-8 :weight normal :height 1.0)))
        (face-spec-set face `((t :inherit variable-pitch :family ,my-sans-font
                                 ,@spec :foreground ,text
                                 :background unspecified :slant normal
                                 :overline nil :underline nil :box nil))
                       'face-override-spec))
      (when (and (stringp faded) (string-prefix-p "#" faded))
        (face-spec-set 'org-ellipsis
                       `((t :inherit nil :foreground ,faded :underline nil))
                       'face-override-spec)))))

(add-hook 'enable-theme-functions #'my-org-heading-faces 96)
(with-eval-after-load 'org
  (my-org-heading-faces)
  (setq org-hidden-keywords '(title author date)
        org-ellipsis "..."
        org-startup-indented nil
        org-hide-leading-stars nil
        org-adapt-indentation nil
        org-preview-latex-default-process 'dvisvgm
        org-preview-latex-image-directory (my-state-file "ltximg/")
        org-format-latex-options
        (plist-put (plist-put org-format-latex-options :scale 1.4)
                   :background "Transparent")
        org-latex-pdf-process
        '("latexmk -f -pdf -%latex -interaction=nonstopmode -output-directory=%o %f"))
  (add-hook 'org-tab-first-hook #'my-org-cycle-only-current-subtree))

(defun my-org-cycle-only-current-subtree (&optional arg)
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

(defun my-org-dwim-at-point ()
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

(defun my-org-return ()
  "Act on the element at point in normal state; insert a newline otherwise."
  (interactive)
  (if (bound-and-true-p meow-normal-mode)
      (my-org-dwim-at-point)
    (org-return)))

(with-eval-after-load 'org
  (dolist (key '("M-<up>" "M-<down>" "M-<left>" "M-<right>"))
    (keymap-unset org-mode-map key t))
  (keymap-set org-mode-map "M-h" #'org-metaleft)
  (keymap-set org-mode-map "M-l" #'org-metaright)
  (keymap-set org-mode-map "M-H" #'org-shiftmetaleft)
  (keymap-set org-mode-map "M-L" #'org-shiftmetaright)
  (keymap-set org-mode-map "RET" #'my-org-return))

(defun my-org-progress-tag (cookie)
  "Return a progress bar for the statistics COOKIE, like [2/5] or [40%]."
  (when (display-graphic-p)
    (let* ((text (substring cookie 1 -1))
           (value (if (string-suffix-p "%" text)
                      (/ (string-to-number text) 100.0)
                    (pcase-let ((`(,done ,total) (split-string text "/")))
                      (/ (float (string-to-number done)) (max 1 (string-to-number total)))))))
      (my-svg-progress text value
                            (face-foreground (if (>= value 1) 'my-faded 'my-salient)
                                             nil t)))))

(defun my-org-date-tag (date)
  "Return the tag for the timestamp DATE, outlined, faded when inactive."
  (when (display-graphic-p)
    (my-svg-tag (substring date 1 -1)
                     (face-foreground (if (string-prefix-p "<" date) 'my-salient 'my-faded)
                                      nil t))))

(defun my-org-priority-tag (cookie)
  "Return the tag for the priority COOKIE, like [#A]."
  (when (display-graphic-p)
    (let ((priority (substring cookie 2 -1)))
      (my-svg-tag priority
                       (face-foreground (pcase priority
                                          ("A" 'my-popout)
                                          ("B" 'my-salient)
                                          (_ 'my-faded))
                                        nil t)))))

(defun my-org-todo-tag (keyword)
  "Return the tag for the heading's todo KEYWORD."
  (when (display-graphic-p)
    (my-keyword-tag keyword)))

(defun my-org-heading-tag (tag)
  "Return the tag for TAG, one of `:tag' or `:tag:', when it ends a heading."
  (when (and (display-graphic-p)
             (save-match-data
               (save-excursion
                 (goto-char (match-beginning 1))
                 (and (org-at-heading-p)
                      (looking-at-p ":\\(?:[[:alnum:]_@#%]+:\\)+[ \t]*$")))))
    (my-svg-tag (string-trim tag ":" ":")
                     (face-foreground 'my-popout nil t))))

(defun my-org-svg-tags ()
  "Draw todo keywords, priorities, progress, dates and tags as svg tags."
  (my-svg-tags
   '(("\\(:[[:alnum:]_@#%]+\\)" my-org-heading-tag)
     ("\\(:[[:alnum:]_@#%]+:\\)[ \t]*$" my-org-heading-tag)
     ("\\(<[0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}[^>\n]*>\\)" my-org-date-tag)
     ("\\(\\[[0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}[^]\n]*\\]\\)" my-org-date-tag)
     ("\\(\\[#[A-Z0-9]\\]\\)" my-org-priority-tag)
     ("\\(\\[[0-9]+/[0-9]+\\]\\)" my-org-progress-tag)
     ("\\(\\[[0-9]\\{1,3\\}%\\]\\)" my-org-progress-tag)
     ("^\\*+ \\(TODO\\|NEXT\\|WAIT\\|DONE\\|CANCELLED\\)\\_>" my-org-todo-tag))))

(add-hook 'org-mode-hook #'my-org-svg-tags)

(use-package org-fragtog
  :hook (org-mode . org-fragtog-mode))

(use-package org-appear
  :hook (org-mode . org-appear-mode)
  :custom
  (org-appear-trigger 'manual)
  (org-appear-autolinks t)
  (org-appear-autoemphasis t)
  (org-appear-autoentities t)
  (org-appear-inside-latex t)
  :config
  (defun my-org-appear-meow-sync ()
    "Enable `org-appear' auto-reveal only while editing in Meow insert state."
    (if org-appear-mode
        (progn
          (add-hook 'meow-insert-enter-hook #'org-appear-manual-start nil t)
          (add-hook 'meow-insert-exit-hook #'org-appear-manual-stop nil t))
      (remove-hook 'meow-insert-enter-hook #'org-appear-manual-start t)
      (remove-hook 'meow-insert-exit-hook #'org-appear-manual-stop t)))
  (add-hook 'org-appear-mode-hook #'my-org-appear-meow-sync)
  ;; Sync any buffer whose `org-appear-mode' autoload triggered this `:config'.
  (dolist (buf (buffer-list))
    (with-current-buffer buf
      (when (bound-and-true-p org-appear-mode)
        (my-org-appear-meow-sync)))))

(use-package org-tidy
  :hook (org-mode . org-tidy-mode)
  :custom
  (org-tidy-properties-style 'invisible)
  (org-tidy-general-drawer-flag nil))

(with-eval-after-load 'org-agenda
  (setq org-agenda-tags-column 0
        org-agenda-block-separator (propertize (make-string 72 ?─) 'face 'my-faded)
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
  (set-face-attribute 'org-super-agenda-header nil :inherit 'my-strong
                      :family my-font :weight 'semibold :height 1.0)
  (org-super-agenda-mode 1))

(defvar my-agenda-inbox-block
  '(tags "LEVEL=2+CATEGORY=\"inbox\""
         ((org-agenda-overriding-header "Inbox · SPC n v sorts it"))))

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
            ,my-agenda-inbox-block
            (stuck "" ((org-agenda-overriding-header "Projects without a next action")))))
          ("w" "Week in review"
           ((agenda "" ((org-agenda-span 7)
                        (org-agenda-start-day "-6d")
                        (org-agenda-start-on-weekday nil)
                        (org-agenda-show-log 'only)
                        (org-agenda-log-mode-items '(closed))
                        (org-agenda-archives-mode t)
                        (org-agenda-overriding-header "Done this week")))
            ,my-agenda-inbox-block
            (stuck "" ((org-agenda-overriding-header "Projects without a next action")))
            (todo "WAIT" ((org-agenda-overriding-header "Waiting")))
            (tags "someday+LEVEL=2" ((org-agenda-overriding-header "Someday"))))))))

(defun my-roam-template (key type &optional body)
  "Return an org-roam capture template for notes of TYPE under KEY."
  `(,key ,type plain ,(concat (or body "") "%?")
         :target (file+head "${slug}.org"
                            ,(format "#+title: ${title}\n#+filetags: :%s:\n\n" type))
         :unnarrowed t))

(use-package org-roam
  :after org
  :demand t
  :custom
  (org-roam-directory (my-org-file "notes/"))
  (org-roam-db-location (my-state-file "org-roam.db"))
  (org-roam-extract-new-file-path "${slug}.org")
  (org-roam-node-display-template
   (concat "${title:*} " (propertize "${tags:30}" 'face 'shadow)))
  (org-roam-capture-templates
   (list (my-roam-template "p" "permanent")
         (my-roam-template "l" "literature" "source: ")
         (my-roam-template "h" "hub")))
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

(defun my-capture ()
  "Capture a thought or task into the inbox."
  (interactive)
  (org-capture nil "i"))

(defun my-agenda ()
  "Show today's agenda, next actions and the inbox."
  (interactive)
  (org-agenda nil "d"))

(defun my-weekly-review ()
  "Show the week in review."
  (interactive)
  (org-agenda nil "w"))

(defun my-inbox-item-p ()
  "Return non-nil when point is on an item under the GTD inbox heading."
  (and buffer-file-name
       (file-equal-p buffer-file-name my-gtd-file)
       (not (org-before-first-heading-p))
       (save-excursion
         (org-back-to-heading t)
         (and (> (org-outline-level) 1)
              (equal (org-get-category) "inbox")))))

(defun my-goto-first-inbox-item ()
  "Move to the first inbox item and return non-nil if there is one."
  (let ((inbox (org-find-exact-headline-in-buffer "Inbox")))
    (when inbox
      (goto-char inbox)
      (org-goto-first-child))))

(defun my-process-heading ()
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

(defun my-process-item ()
  "Turn the inbox item at point into a task or a note, or delete it."
  (interactive)
  (let ((marker (and (derived-mode-p 'org-agenda-mode) (org-get-at-bol 'org-hd-marker))))
    (when marker
      (pop-to-buffer-same-window (marker-buffer marker))
      (goto-char marker))
    (unless (my-inbox-item-p)
      (find-file my-gtd-file)
      (widen)
      (unless (my-goto-first-inbox-item)
        (goto-char (point-min))))
    (if (my-inbox-item-p)
        (my-process-heading)
      (message "Inbox is empty"))))

(defun my-notes-search ()
  "Search the notes directory."
  (interactive)
  (consult-ripgrep org-directory))

(defvar nano-agenda-busy-foregrounds (make-list 10 nil)
  "Busy levels shown in the calendar; nano-agenda 0.3 reads but never defines it.")

(defun my-nano-agenda-palette ()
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
  (setf (alist-get 'modus nano-agenda-palettes) (my-nano-agenda-palette))
  (setq nano-agenda-palette 'modus)
  (pcase-dolist (`(,face . ,role)
                 '((nano-agenda-time . my-faded) (nano-agenda-weekend . my-faded)
                   (nano-agenda-holidays . my-faded) (nano-agenda-outday . my-faded)
                   (nano-agenda-day-name . my-faded) (nano-agenda-button . my-faded)
                   (nano-agenda-current-day . my-strong)
                   (nano-agenda-month-name . my-strong)
                   (nano-agenda-mouse . my-subtle)))
    (set-face-attribute face nil :inherit role))
  (add-hook 'nano-agenda-mode-hook #'meow-motion-mode))

(use-package ox-pandoc
  :after ox)

(use-package ox-epub
  :after ox)
