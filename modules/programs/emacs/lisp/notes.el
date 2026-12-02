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
  '((t :inherit shadow))
  "Face for secondary text in notes: the title, meta lines and dates.")

(defface nixmacs-org-note-link
  '((t :inherit link))
  "Face for links to other notes.")

(defface nixmacs-org-web-link
  '((t :inherit (font-lock-type-face link)))
  "Face for links to web pages.")

(defface nixmacs-org-salient
  '((t :inherit font-lock-function-name-face :weight normal))
  "Face for the one accent in notes: markers, bullets, bold and the title.")

(defface nixmacs-org-popout
  '((t :inherit error :weight normal))
  "Face for the second accent in notes.")

(defface nixmacs-org-bold
  '((t :inherit (bold nixmacs-org-salient)))
  "Face for bold text in notes.")

(defface nixmacs-org-checked
  '((t :inherit nixmacs-org-faded :strike-through t))
  "Face for the text of checked list items.")

(defface nixmacs-org-table-header
  '((t :inherit nixmacs-org-salient :weight semibold))
  "Face for the first row of a table with a rule below it.")

(defun nixmacs-org-salient-color ()
  "Return the accent color of notes."
  (face-foreground 'nixmacs-org-salient nil t))

(defun nixmacs-org-faces (&rest _)
  "Color notes by role: strong headings, one salient accent, faded meta text."
  (when (featurep 'org)
    (set-face-attribute 'nixmacs-org-faded nil :inherit 'nixmacs-faded)
    (dotimes (level 8)
      (set-face-attribute (intern (format "org-level-%d" (1+ level))) nil
                          :inherit 'default :height 1.0 :weight 'semibold
                          :foreground 'unspecified))
    (let ((pill (nixmacs-shade 0.1))
          (subtle (nixmacs-shade 0.06)))
      (set-face-attribute 'org-code nil :inherit 'nixmacs-org-salient
                          :foreground 'unspecified :background pill)
      (set-face-attribute 'org-verbatim nil :inherit 'nixmacs-org-popout
                          :foreground 'unspecified :background pill)
      (set-face-attribute 'org-block nil :inherit 'default :background subtle :extend t))
    (set-face-attribute 'org-document-title nil :inherit 'nixmacs-org-salient
                        :foreground 'unspecified
                        :height 1.4 :weight 'semibold)
    (set-face-attribute 'org-document-info nil :inherit 'nixmacs-org-faded
                        :foreground 'unspecified :height 1.0)
    (set-face-attribute 'org-ellipsis nil :inherit 'nixmacs-org-faded :foreground 'unspecified
                        :underline nil :weight 'normal)
    (dolist (face '(org-meta-line org-drawer org-special-keyword org-property-value
                    org-block-begin-line org-block-end-line org-date org-checkbox
                    org-checkbox-statistics-todo org-checkbox-statistics-done))
      (set-face-attribute face nil :inherit 'nixmacs-org-faded :foreground 'unspecified
                          :background 'unspecified :slant 'normal :height 0.9))
    (dolist (face '(org-block-begin-line org-block-end-line))
      (set-face-attribute face nil :background (face-background 'org-block nil t) :extend t))
    (set-face-attribute 'org-headline-done nil :inherit 'nixmacs-org-faded
                        :foreground 'unspecified :strike-through nil)
    (set-face-attribute 'org-quote nil :inherit 'default :background 'unspecified
                        :slant 'italic)
    (set-face-attribute 'org-agenda-structure nil
                        :height 1.0 :weight 'semibold)
    (set-face-attribute 'org-agenda-date-today nil :height 1.0 :weight 'semibold
                        :slant 'normal)))

(add-hook 'enable-theme-functions #'nixmacs-org-faces 95)

(with-eval-after-load 'org
  (setq org-startup-indented t
        org-startup-with-inline-images t
        org-image-actual-width '(560)
        org-hide-emphasis-markers t
        org-pretty-entities t
        org-pretty-entities-include-sub-superscripts nil
        org-use-sub-superscripts '{}
        org-ellipsis " ⤵"
        org-tags-column 0
        org-auto-align-tags nil
        org-fontify-done-headline t
        org-fontify-todo-headline nil
        org-fontify-quote-and-verse-blocks t
        org-fontify-whole-heading-line nil
        org-src-fontify-natively t
        org-highlight-latex-and-related '(native)
        org-blank-before-new-entry '((heading . t) (plain-list-item . auto))
        org-emphasis-alist '(("*" nixmacs-org-bold)
                             ("/" italic)
                             ("_" underline)
                             ("=" org-verbatim verbatim)
                             ("~" org-code verbatim)
                             ("+" (:strike-through t))))
  (org-link-set-parameters "id" :face 'nixmacs-org-note-link)
  (dolist (type '("http" "https"))
    (org-link-set-parameters type :face 'nixmacs-org-web-link))
  (nixmacs-org-faces))

(defun nixmacs-org-keyword-label (keyword)
  "Return the label for todo KEYWORD."
  (let ((text (face-foreground 'default nil t))
        (accent (face-foreground 'font-lock-function-name-face nil t)))
    (pcase keyword
      ("NEXT" (nixmacs-svg-label keyword text t))
      ("TODO" (nixmacs-svg-label keyword accent t))
      ("WAIT" (nixmacs-svg-label keyword accent))
      (_ (nixmacs-svg-label keyword (nixmacs-faded-color))))))

(defun nixmacs-org-priority-label (priority)
  "Return the label for PRIORITY, a character from A to C."
  (pcase priority
    (?A (nixmacs-svg-label "A" (face-foreground 'error nil t) t))
    (?B (nixmacs-svg-label "B" (face-foreground 'font-lock-function-name-face nil t)))
    (_ (nixmacs-svg-label (string priority) (nixmacs-faded-color)))))

(defun nixmacs-org-tag-labels (start end)
  "Show the tags between START and END as labels and return their pixel width."
  (let ((color (nixmacs-mix-colors (face-foreground 'default nil t)
                                   (face-background 'default nil t) 0.7))
        (width 0))
    (save-excursion
      (goto-char start)
      (while (re-search-forward ":\\([^:\n]+\\)" (1- end) t)
        (let ((image (nixmacs-svg-label (match-string 1) color)))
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
        (add-face-text-property (- (point) 2) (1- (point)) 'nixmacs-org-salient)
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

(defvar nixmacs-org-bullet-glyphs ["◆" "◈" "◇" "⬖" "⬗"]
  "List bullets for each nesting depth, repeated past the last one.")

(defun nixmacs-org-list-depth ()
  "Return how deeply the list item on this line is nested."
  (save-excursion
    (let ((indent (current-indentation))
          (depth 0))
      (while (and (> indent 0) (zerop (forward-line -1)) (not (looking-at-p "\\*+ ")))
        (unless (looking-at-p "[ \t]*$")
          (let ((column (current-indentation)))
            (when (< column indent)
              (if (looking-at-p "[ \t]*\\(?:[-+*]\\|[0-9]+[.)]\\)\\(?: \\|$\\)")
                  (setq depth (1+ depth) indent column)
                (setq indent 0))))))
      depth)))

(defun nixmacs-org-bullet-color (depth)
  "Return the bullet color at DEPTH, fading from the accent toward the text."
  (nixmacs-mix-colors (nixmacs-org-salient-color) (face-foreground 'default nil t)
                      (max 0.2 (- 1 (* 0.3 depth)))))

(defun nixmacs-org-checkbox-label (state)
  "Return the label for a checkbox in STATE, a character in [X], [-] or [ ]."
  (pcase state
    (?X (nixmacs-svg-label "DONE" (nixmacs-faded-color)))
    (?- (nixmacs-svg-label "HALF" (face-foreground 'nixmacs-org-popout nil t)))
    (_ (nixmacs-svg-label "TODO" (nixmacs-org-salient-color)))))

(defun nixmacs-org-bullets (limit)
  "Draw list bullets by depth and checkboxes as labels up to LIMIT."
  (while (re-search-forward "^[ \t]*\\([-+*]\\|[0-9]+[.)]\\)\\(?: \\|$\\)" limit t)
    (let ((start (match-beginning 1))
          (end (match-end 1)))
      (unless (or (and (eq (char-after start) ?*) (= start (line-beginning-position)))
                  (save-match-data (org-in-block-p '("src" "example" "export"))))
        (let ((depth (nixmacs-org-list-depth)))
          (if (memq (char-after start) '(?- ?+ ?*))
              (put-text-property start end 'display
                                 (propertize (aref nixmacs-org-bullet-glyphs
                                                   (mod depth (length nixmacs-org-bullet-glyphs)))
                                             'face `(:foreground ,(nixmacs-org-bullet-color depth))))
            (add-face-text-property start end 'nixmacs-org-salient)))
        (when (looking-at "\\[\\([ X-]\\)\\]")
          (put-text-property (match-beginning 0) (match-end 0) 'display
                             (nixmacs-org-checkbox-label (string-to-char (match-string 1))))
          (when (and (equal (match-string 1) "X") (looking-at "\\[X\\][ \t]+\\(.+\\)"))
            (add-face-text-property (match-beginning 1) (match-end 1) 'nixmacs-org-checked))))))
  nil)

(defun nixmacs-org-table-headers (limit)
  "Give the first row of each table with a rule under it the header face, up to LIMIT."
  (while (re-search-forward "^[ \t]*|[^-\n].*\n[ \t]*|-" limit t)
    (goto-char (match-beginning 0))
    (unless (save-excursion (and (zerop (forward-line -1)) (looking-at-p "[ \t]*|")))
      (add-face-text-property (point) (line-end-position) 'nixmacs-org-table-header))
    (forward-line 1))
  nil)

(defun nixmacs-org-quote-bars (limit)
  "Draw an accent bar before each line of quote blocks up to LIMIT."
  (let ((case-fold-search t)
        (bar (propertize "▎ " 'face 'nixmacs-org-salient)))
    (while (re-search-forward "^[ \t]*#\\+begin_quote.*$" limit t)
      (let ((end (save-excursion
                   (and (re-search-forward "^[ \t]*#\\+end_quote" nil t)
                        (line-beginning-position)))))
        (while (and end (< (point) (1- end)))
          (put-text-property (point) (1+ (point)) 'display (concat "\n" bar))
          (forward-line 1)
          (end-of-line)))))
  nil)

(defun nixmacs-org-setup-buffer ()
  "Set up an Org buffer for reading and writing prose."
  (setq-local line-spacing 0.25)
  (require 'svg-lib)
  (add-to-list (make-local-variable 'font-lock-extra-managed-props) 'display)
  (font-lock-add-keywords nil '((nixmacs-org-labels) (nixmacs-org-bullets)
                                (nixmacs-org-table-headers) (nixmacs-org-quote-bars))
                          t)
  (add-hook 'before-save-hook #'nixmacs-org-format-buffer nil t))

(defun nixmacs-org-format-buffer ()
  "Realign every table and recount progress cookies in this buffer."
  (save-excursion
    (org-table-map-tables #'org-table-align t)
    (org-update-statistics-cookies 'all)))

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
  (org-modern-star 'replace)
  (org-modern-replace-stars "◉◎●○∘")
  (org-modern-hide-stars 'leading)
  (org-modern-list nil)
  (org-modern-checkbox nil)
  (org-modern-block-fringe 2)
  (org-modern-keyword '(("title" . "") ("filetags" . "") (t . t)))
  (org-modern-horizontal-rule (concat (make-string 22 ?─) "  ✦  " (make-string 21 ?─)))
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
