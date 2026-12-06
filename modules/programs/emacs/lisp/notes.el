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
  (org-modern-star 'replace)
  (org-modern-replace-stars '(""))
  (org-modern-hide-stars "")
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

(defface nixmacs-prose
  '((t :family "Roboto Slab"))
  "Face for prose in Org buffers, as NANO writer's body text.")

(defconst nixmacs-org-heading-font "Roboto"
  "Font of Org titles and headings, as in NANO writer.")

(defun nixmacs-org-writer-faces (&rest _)
  "Style the Org title and headings as NANO writer does, in Modus colors."
  (let ((text (face-foreground 'default nil t))
        (faded (nixmacs-faded-color))
        (rule (nixmacs-shade 0.16)))
    (when (seq-every-p (lambda (color) (and (stringp color) (string-prefix-p "#" color)))
                       (list text faded rule))
      (pcase-dolist (`(,face . ,spec)
                     `((org-document-title :height 1.8 :weight semibold :foreground ,text)
                       (org-level-1 :height 1.45 :weight semibold :foreground ,text
                                    :overline ,rule)
                       (org-level-2 :height 1.2 :weight semibold :foreground ,faded)
                       (org-level-3 :height 1.1 :weight semibold :foreground ,text)
                       (org-level-4 :weight semibold :foreground ,text)
                       (org-level-5 :weight semibold :foreground ,text)
                       (org-level-6 :weight semibold :foreground ,text)
                       (org-level-7 :weight semibold :foreground ,text)
                       (org-level-8 :weight semibold :foreground ,text)))
        (face-spec-set face `((t :inherit nil :family ,nixmacs-org-heading-font ,@spec
                                 :background unspecified :slant normal :box nil))
                       'face-override-spec))
      (face-spec-set 'olivetti-fringe
                     `((t :background ,(face-background 'default nil t)))
                     'face-override-spec))))

(add-hook 'enable-theme-functions #'nixmacs-org-writer-faces 96)
(with-eval-after-load 'org
  (nixmacs-org-writer-faces)
  (setq org-hidden-keywords '(title author date)
        org-hide-leading-stars nil
        org-startup-indented nil
        org-num-skip-unnumbered t
        org-num-skip-footnotes t
        org-num-skip-commented t
        org-num-format-function #'nixmacs-org-num-format))

(defun nixmacs-org-num-format (numbering)
  "Number a heading as NANO writer does: \"1 | \" on level 1, \"1.1 — \" below."
  (let ((level (length numbering)))
    (propertize (concat (mapconcat #'number-to-string numbering ".")
                        (if (= level 1) " | " " — "))
                'face `(:inherit ,(nth (1- (min level 8)) org-level-faces)
                        :foreground ,(nixmacs-faded-color)))))

(use-package mixed-pitch
  :commands mixed-pitch-mode
  :custom
  (mixed-pitch-face 'nixmacs-prose)
  (mixed-pitch-set-height nil)
  :config
  (dolist (face '(org-checkbox org-modern-symbol org-modern-label org-modern-block-name org-num-face
                  org-modern-horizontal-rule org-drawer org-property-value org-special-keyword
                  nixmacs-faded))
    (add-to-list 'mixed-pitch-fixed-pitch-faces face)))

(defun nixmacs-org-writer ()
  "Lay out an Org buffer as NANO writer: prose font, centered measure,
numbered headings outside novels."
  (mixed-pitch-mode 1)
  (setq-local olivetti-body-width 72)
  (olivetti-mode 1)
  (unless (nixmacs-novel-root)
    (org-num-mode 1)))

(add-hook 'org-mode-hook #'nixmacs-org-writer)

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

(defun nixmacs-org-progress-tag (cookie)
  "Return a progress bar for the statistics COOKIE, like [2/5] or [40%]."
  (when (display-graphic-p)
    (let* ((text (substring cookie 1 -1))
           (value (if (string-suffix-p "%" text)
                      (/ (string-to-number text) 100.0)
                    (pcase-let ((`(,done ,total) (split-string text "/")))
                      (/ (float (string-to-number done)) (max 1 (string-to-number total)))))))
      (nixmacs-svg-progress text value
                            (face-foreground (if (>= value 1) 'nixmacs-faded 'nixmacs-salient)
                                             nil t)))))

(defun nixmacs-org-date-tag (date)
  "Return the tag for the timestamp DATE, outlined, faded when inactive."
  (when (display-graphic-p)
    (nixmacs-svg-tag (substring date 1 -1)
                     (face-foreground (if (string-prefix-p "<" date) 'nixmacs-salient 'nixmacs-faded)
                                      nil t))))

(defun nixmacs-org-priority-tag (cookie)
  "Return the tag for the priority COOKIE, like [#A]."
  (when (display-graphic-p)
    (let ((priority (substring cookie 2 -1)))
      (nixmacs-svg-tag priority
                       (face-foreground (pcase priority
                                          ("A" 'nixmacs-popout)
                                          ("B" 'nixmacs-salient)
                                          (_ 'nixmacs-faded))
                                        nil t)))))

(defun nixmacs-org-todo-tag (keyword)
  "Return the tag for the heading's todo KEYWORD."
  (when (display-graphic-p)
    (nixmacs-keyword-tag keyword)))

(defun nixmacs-org-heading-tag (tag)
  "Return the tag for TAG, one of `:tag' or `:tag:', when it ends a heading."
  (when (and (display-graphic-p)
             (save-match-data
               (save-excursion
                 (goto-char (match-beginning 1))
                 (and (org-at-heading-p)
                      (looking-at-p ":\\(?:[[:alnum:]_@#%]+:\\)+[ \t]*$")))))
    (nixmacs-svg-tag (string-trim tag ":" ":")
                     (face-foreground 'nixmacs-popout nil t))))

(defun nixmacs-org-svg-tags ()
  "Draw todo keywords, priorities, progress, dates and tags as svg tags."
  (nixmacs-svg-tags
   '(("\\(:[[:alnum:]_@#%]+\\)" nixmacs-org-heading-tag)
     ("\\(:[[:alnum:]_@#%]+:\\)[ \t]*$" nixmacs-org-heading-tag)
     ("\\(<[0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}[^>\n]*>\\)" nixmacs-org-date-tag)
     ("\\(\\[[0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}[^]\n]*\\]\\)" nixmacs-org-date-tag)
     ("\\(\\[#[A-Z0-9]\\]\\)" nixmacs-org-priority-tag)
     ("\\(\\[[0-9]+/[0-9]+\\]\\)" nixmacs-org-progress-tag)
     ("\\(\\[[0-9]\\{1,3\\}%\\]\\)" nixmacs-org-progress-tag)
     ("^\\*+ \\(TODO\\|NEXT\\|WAIT\\|DONE\\|CANCELLED\\)\\_>" nixmacs-org-todo-tag))))

(add-hook 'org-mode-hook #'nixmacs-org-svg-tags)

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
