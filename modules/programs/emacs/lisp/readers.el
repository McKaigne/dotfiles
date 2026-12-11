;;; readers.el -*- lexical-binding: t -*-

(defun my-pdf-setup ()
  "Configure clean dark rendering inside `pdf-view-mode'."
  (setq-local cursor-type nil)
  (pdf-view-midnight-minor-mode 1))

(use-package pdf-tools
  :mode ("\\.[pP][dD][fF]\\'" . pdf-view-mode)
  :magic ("%PDF" . pdf-view-mode)
  :custom
  (pdf-view-display-size 'fit-width)
  (pdf-view-use-scaling t)
  (pdf-view-use-imagemagick nil)
  (pdf-annot-activate-created-annotations t)
  :hook (pdf-view-mode . my-pdf-setup)
  :config
  (pdf-tools-install-noverify)
  (keymap-set pdf-view-mode-map "C-s" #'isearch-forward))

(use-package saveplace-pdf-view
  :after pdf-tools
  :demand t)

(defun my-nov-setup ()
  "Render EPUB prose in `my-serif-font' (IBM Plex Serif)."
  (face-remap-add-relative 'variable-pitch :family my-serif-font :height 1.12))

(use-package nov
  :mode ("\\.epub\\'" . nov-mode)
  :custom
  (nov-text-width 80)
  (nov-save-place-file (my-state-file "nov-places"))
  :hook (nov-mode . my-nov-setup))

(defun my-csv-setup ()
  "Align columns cleanly in CSV/TSV buffers under 2 MiB."
  (when (and (derived-mode-p 'csv-mode)
             (not (derived-mode-p 'my-sheet-mode)))
    (setq-local truncate-lines t)
    (csv-guess-set-separator)
    (when (< (buffer-size) (* 2 1024 1024))
      (csv-align-mode 1))))

(use-package csv-mode
  :mode ("\\.[CcTt][Ss][Vv]\\'" . csv-mode)
  :custom
  (csv-align-padding 2)
  :hook (csv-mode . my-csv-setup))

(defvar-local my-sheet-file nil
  "Path to the spreadsheet file backing this `my-sheet-mode' buffer.")
(defvar-local my-sheet-names nil
  "List of sheet names in `my-sheet-file'.")
(defvar-local my-sheet-current nil
  "Currently displayed sheet name in this `my-sheet-mode' buffer.")
(defvar-local my-sheet-header-overlay nil
  "Header row highlight overlay in this `my-sheet-mode' buffer.")

(defun my-sheet--list-sheets (file)
  "Return the list of sheet names in FILE via `emacs-sheet'."
  (with-temp-buffer
    (let ((status (call-process "emacs-sheet" nil (list (current-buffer) nil) nil
                                "--list" (expand-file-name file))))
      (when (zerop status)
        (split-string (buffer-string) "\n" t)))))

(defun my-sheet--render (&optional sheet)
  "Render SHEET (or the current/first sheet) from `my-sheet-file'."
  (unless (and my-sheet-file (file-readable-p my-sheet-file))
    (user-error "Spreadsheet file is missing or unreadable"))
  (unless my-sheet-names
    (setq my-sheet-names (my-sheet--list-sheets my-sheet-file)))
  (let* ((target (or sheet my-sheet-current (car my-sheet-names)))
         (inhibit-read-only t)
         (errfile (make-temp-file "emacs-sheet-err"))
         status)
    (unless target
      (delete-file errfile)
      (user-error "No sheets found in %s" (file-name-nondirectory my-sheet-file)))
    (unwind-protect
        (progn
          (when (bound-and-true-p csv-align-mode)
            (csv-align-mode -1))
          (erase-buffer)
          (set-buffer-multibyte t)
          (setq status (call-process "emacs-sheet" nil (list t errfile) nil
                                     "--sheet" target (expand-file-name my-sheet-file)))
          (unless (zerop status)
            (let ((err (with-temp-buffer
                         (insert-file-contents errfile)
                         (string-trim (buffer-string)))))
              (error "%s" (if (string-empty-p err) "emacs-sheet failed" err)))))
      (ignore-errors (delete-file errfile)))
    (setq my-sheet-current target)
    (setq-local csv-separators '(",")
                truncate-lines t)
    (when (< (buffer-size) (* 2 1024 1024))
      (csv-align-mode 1))
    (when (overlayp my-sheet-header-overlay)
      (delete-overlay my-sheet-header-overlay))
    (unless (= (point-min) (point-max))
      (let ((ov (make-overlay (point-min) (save-excursion (goto-char (point-min)) (line-end-position)))))
        (overlay-put ov 'face 'my-strong)
        (setq my-sheet-header-overlay ov)))
    (goto-char (point-min))
    (set-buffer-modified-p nil)
    (force-mode-line-update)))

(defun my-sheet-select-sheet (sheet)
  "Switch the displayed spreadsheet to SHEET."
  (interactive
   (let ((sheets (or my-sheet-names
                     (and my-sheet-file (my-sheet--list-sheets my-sheet-file)))))
     (unless sheets
       (user-error "No sheets available"))
     (list (completing-read "Sheet: " sheets nil t))))
  (my-sheet--render sheet))

(defun my-sheet-next-sheet (&optional step)
  "Switch to the next sheet (or STEP sheets forward) in this workbook."
  (interactive "p")
  (when (> (length my-sheet-names) 1)
    (let* ((idx (or (cl-position my-sheet-current my-sheet-names :test #'equal) 0))
           (next (mod (+ idx (or step 1)) (length my-sheet-names))))
      (my-sheet--render (nth next my-sheet-names)))))

(defun my-sheet-prev-sheet (&optional step)
  "Switch to the previous sheet (or STEP sheets backward) in this workbook."
  (interactive "p")
  (my-sheet-next-sheet (- (or step 1))))

(defun my-sheet-refresh (&rest _)
  "Reload sheet names and re-render the current sheet from disk."
  (interactive)
  (when my-sheet-file
    (setq my-sheet-names (my-sheet--list-sheets my-sheet-file))
    (my-sheet--render my-sheet-current)))

(defvar my-sheet-mode-map
  (let ((map (make-sparse-keymap)))
    (keymap-set map "s" #'my-sheet-select-sheet)
    (keymap-set map "]" #'my-sheet-next-sheet)
    (keymap-set map "[" #'my-sheet-prev-sheet)
    (keymap-set map "g" #'my-sheet-refresh)
    (keymap-set map "q" #'quit-window)
    map)
  "Keymap for `my-sheet-mode'.")

(define-derived-mode my-sheet-mode csv-mode "Sheet"
  "Read-only aligned table viewer for `.xlsx', `.xlsm', `.xls', and `.ods' files."
  :interactive nil
  (let ((file (or my-sheet-file buffer-file-name)))
    (when file
      (setq my-sheet-file file
            buffer-file-name nil))
    (auto-save-mode -1)
    (setq-local revert-buffer-function #'my-sheet-refresh)
    (when my-sheet-file
      (my-sheet--render))
    (read-only-mode 1)
    (set-buffer-modified-p nil)))

(add-to-list 'auto-mode-alist '("\\.\\(?:xlsx\\|xlsm\\|xls\\|ods\\)\\'" . my-sheet-mode))

(defun my-sqlite-view-file ()
  "Open a SQLite 3 database file directly in `sqlite-mode'."
  (require 'sqlite-mode)
  (if (and buffer-file-name (sqlite-available-p) (not (file-remote-p buffer-file-name)))
      (let ((file buffer-file-name))
        (setq buffer-file-name nil)
        (rename-buffer (generate-new-buffer-name
                        (format "*SQLite %s*" (file-name-nondirectory file))))
        (let ((inhibit-read-only t))
          (erase-buffer)
          (set-buffer-multibyte t))
        (sqlite-mode)
        (setq-local sqlite--db (sqlite-open file))
        (unless (sqlitep sqlite--db)
          (error "`sqlite-open' failed on %s" file))
        (add-hook 'kill-buffer-hook
                  (lambda ()
                    (when (sqlitep sqlite--db)
                      (sqlite-close sqlite--db)))
                  nil t)
        (sqlite-mode-list-tables)
        (set-buffer-modified-p nil)
        (goto-char (point-min)))
    (normal-mode)))

(add-to-list 'magic-mode-alist '("\\`SQLite format 3\000" . my-sqlite-view-file))

(use-package sqlite-mode-extras
  :after sqlite-mode
  :bind (:map sqlite-mode-map
         ("n" . next-line)
         ("p" . previous-line)
         ("b" . sqlite-mode-extras-backtab-dwim)
         ("f" . sqlite-mode-extras-tab-dwim)
         ("<tab>" . sqlite-mode-extras-tab-dwim)
         ("<backtab>" . sqlite-mode-extras-backtab-dwim)
         ("RET" . sqlite-mode-extras-ret-dwim)
         ("+" . sqlite-mode-extras-add-row)
         ("D" . sqlite-mode-extras-delete-row-dwim)
         ("DEL" . sqlite-mode-extras-delete-row-dwim)
         ("C" . sqlite-mode-extras-compose-and-execute)
         ("E" . sqlite-mode-extras-execute)
         ("S" . sqlite-mode-extras-execute-and-display-select-query)
         ("g" . sqlite-mode-extras-refresh)))
