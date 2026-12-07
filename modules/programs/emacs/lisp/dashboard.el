;;; dashboard.el -*- lexical-binding: t -*-

(defvar nixmacs-homepage "https://github.com/McKaigne/dotfiles")
(defvar nixmacs-dashboard-recover-layout nil)

(defun nixmacs-browse-homepage ()
  "Visit the dotfiles repository."
  (interactive)
  (browse-url nixmacs-homepage))

(defun nixmacs-restore-session ()
  "Restore the last saved desktop session."
  (interactive)
  (nixmacs-quit-dashboard)
  (desktop-read))

(defun nixmacs-open-settings ()
  "Open this Emacs config's source in the system flake."
  (interactive)
  (nixmacs-quit-dashboard)
  (dired nixmacs-config-source))

(defun nixmacs-update-system ()
  "Rebuild and switch the system in a terminal."
  (interactive)
  (ghostel)
  (ghostel-send-string "git -C /etc/nixos add -A && nh os switch\n"))

(defun nixmacs-open-keybindings ()
  "Open the key reference in another window."
  (interactive)
  (unless (file-readable-p nixmacs-keybindings-file)
    (user-error "Key reference is missing: %s" nixmacs-keybindings-file))
  (pop-to-buffer (find-file-noselect nixmacs-keybindings-file) t)
  (setq buffer-read-only t)
  (goto-char (point-min)))

(defvar nixmacs-splash-buffer-name "*splash*")

(defvar-keymap nixmacs-splash-mode-map
  :parent special-mode-map
  "H" #'nixmacs-browse-homepage
  "O" #'nixmacs-restore-session
  "S" #'nixmacs-open-settings
  "U" #'nixmacs-update-system
  "?" #'nixmacs-open-keybindings
  "g" #'nixmacs-splash-draw
  "q" #'nixmacs-quit-dashboard
  "<escape>" #'nixmacs-quit-dashboard
  "<wheel-up>" #'ignore
  "<wheel-down>" #'ignore
  "<mouse-4>" #'ignore
  "<mouse-5>" #'ignore
  "<remap> <scroll-up-command>" #'ignore
  "<remap> <scroll-down-command>" #'ignore)

(defun nixmacs-splash-pin (window _start)
  "Keep the splash in WINDOW at its top: it is sized to fit, so it never scrolls."
  (unless (and (= (window-start window) (point-min)) (zerop (window-vscroll window t)))
    (set-window-vscroll window 0 t)
    (set-window-start window (point-min) t)))

(define-derived-mode nixmacs-splash-mode special-mode "Splash"
  "The start page: animated art, the title, a menu and the startup time."
  (setq-local mode-line-format nil
              header-line-format nil
              cursor-type nil
              global-hl-line-mode nil
              scroll-margin 0)
  (add-hook 'window-scroll-functions #'nixmacs-splash-pin nil t)
  (add-hook 'post-command-hook #'nixmacs-splash-follow nil t))

(defvar nixmacs-splash-menu
  '(("nf-md-file_search_outline" "Find file" "SPC f f" find-file)
    ("nf-md-history" "Recent files" "SPC f r" consult-recent-file)
    ("nf-md-text_search" "Search project" "SPC s p" consult-ripgrep)
    ("nf-md-folder_multiple_outline" "Projects" "SPC p p" project-switch-project)
    ("nf-md-restore" "Restore session" "SPC q l" nixmacs-restore-session)))

(defvar nixmacs-splash-width 44)
(defvar nixmacs-splash-art nil)
(defvar nixmacs-splash-quote nil)
(defvar nixmacs-splash-arts (make-hash-table :test #'equal))
(defvar nixmacs-splash-frame 0)
(defvar nixmacs-splash-timer nil)
(defvar-local nixmacs-splash-art-start nil)
(defvar-local nixmacs-splash-row-overlay nil)
(defvar-local nixmacs-splash-row-line nil)

(defun nixmacs-splash-art ()
  "Return the nixmacs-splash as a vector of (DELAY . ROWS) frames.
Pick one of the splashes at random when none is chosen."
  (or nixmacs-splash-art
      (let ((file (seq-random-elt (directory-files nixmacs-splash-directory t "\\.eld\\'"))))
        (setq nixmacs-splash-frame 0
              nixmacs-splash-art
              (with-memoization (gethash file nixmacs-splash-arts)
                (with-temp-buffer
                  (let ((coding-system-for-read 'utf-8))
                    (insert-file-contents file))
                  (vconcat
                   (mapcar (lambda (frame)
                             (cons (car frame)
                                   (mapcar (lambda (runs)
                                             (mapconcat (lambda (run)
                                                          (propertize (car run) 'face
                                                                      `(:foreground ,(cdr run))))
                                                        runs))
                                           (cdr frame))))
                           (read (current-buffer))))))))))

(defun nixmacs-splash-shuffle ()
  "Choose a new splash and quote for the next draw."
  (setq nixmacs-splash-art nil
        nixmacs-splash-quote nil))

(defun nixmacs-splash-show-frame ()
  "Paint the current art frame into the splash."
  (when-let* ((buffer (get-buffer nixmacs-splash-buffer-name)))
    (with-current-buffer buffer
      (when nixmacs-splash-art-start
        (with-silent-modifications
          (let ((position nixmacs-splash-art-start))
            (dolist (row (cdr (aref (nixmacs-splash-art) nixmacs-splash-frame)))
              (put-text-property position (1+ position) 'display row)
              (setq position (+ position 3)))))))))

(defun nixmacs-splash-tick ()
  "Show the next art frame while the splash is on screen."
  (setq nixmacs-splash-timer nil)
  (when (and (buffer-local-value 'nixmacs-splash-art-start
                                 (get-buffer-create nixmacs-splash-buffer-name))
             (get-buffer-window nixmacs-splash-buffer-name 'visible))
    (setq nixmacs-splash-frame (% (1+ nixmacs-splash-frame) (length (nixmacs-splash-art))))
    (nixmacs-splash-show-frame)
    (nixmacs-splash-animate)))

(defun nixmacs-splash-animate ()
  "Schedule the next art frame unless one is already due."
  (unless nixmacs-splash-timer
    (setq nixmacs-splash-timer
          (run-at-time (/ (car (aref (nixmacs-splash-art) nixmacs-splash-frame)) 1000.0)
                       nil #'nixmacs-splash-tick))))

(defun nixmacs-splash-rows ()
  "Return the start of every menu row in the splash."
  (let (rows (position (point-min)))
    (while (setq position (text-property-not-all position (point-max) 'nixmacs-action nil))
      (push position rows)
      (setq position (or (text-property-any position (point-max) 'nixmacs-action nil)
                         (point-max))))
    (nreverse rows)))

(defun nixmacs-splash-follow ()
  "Keep point on a menu row and brighten its icon and label."
  (when-let* ((rows (mapcar (lambda (start) (cons (line-number-at-pos start) start))
                             (nixmacs-splash-rows))))
    (let* ((line (line-number-at-pos))
           (last nixmacs-splash-row-line)
           (row (or (and last (> line last)
                         (cdr (seq-find (lambda (row) (>= (car row) line)) rows)))
                    (and last (< line last)
                         (cdr (seq-find (lambda (row) (<= (car row) line)) (reverse rows))))
                    (cdar (sort rows :key (lambda (row) (abs (- (car row) line))))))))
      (goto-char row)
      (setq cursor-type nil
            nixmacs-splash-row-line (line-number-at-pos row))
      (move-overlay nixmacs-splash-row-overlay row
                    (or (text-property-any row (line-end-position) 'nixmacs-key t)
                        (line-end-position))))))

(defun nixmacs-splash-run ()
  "Run the menu row at point."
  (interactive)
  (when-let* ((action (get-text-property (point) 'nixmacs-action)))
    (call-interactively action)))

(keymap-set nixmacs-splash-mode-map "RET" #'nixmacs-splash-run)

(defun nixmacs-splash-insert-centered (text)
  "Insert TEXT as one line centered in the window."
  (insert (propertize " " 'display `(space :align-to (- center ,(/ (string-width text) 2.0))))
          text
          "\n"))

(defun nixmacs-splash-insert-row (entry)
  "Insert the menu row for ENTRY: (ICON LABEL KEY COMMAND)."
  (pcase-let ((`(,icon ,label ,key ,command) entry)
              (half (/ nixmacs-splash-width 2)))
    (insert (propertize " " 'display `(space :align-to (- center ,half)))
            (propertize
             (concat " " (nerd-icons-mdicon icon :face 'nixmacs-faded) "  " label
                     (propertize (concat (propertize " " 'display
                                                     `(space :align-to (+ center ,(- half (length key) 1))))
                                         (propertize key 'face `(:foreground ,(modus-themes-get-color-value 'keybind t)))
                                         " ")
                                 'nixmacs-key t))
             'nixmacs-action command)
            "\n")))

(defun nixmacs-splash-footer ()
  "Return the startup summary: package count and init time, numbers in violet."
  (let ((number (lambda (n)
                  (propertize (number-to-string n) 'face
                              `(:foreground ,(modus-themes-get-color-value 'magenta-cooler))))))
    (concat (nerd-icons-mdicon "nf-md-lightning_bolt" :face 'nixmacs-faded)
            (propertize " Loaded " 'face 'nixmacs-faded)
            (funcall number (length package-alist))
            (propertize " packages in " 'face 'nixmacs-faded)
            (funcall number
                     (round (* 1000 (float-time (time-subtract (or after-init-time (current-time))
                                                               before-init-time)))))
            (propertize " ms" 'face 'nixmacs-faded))))

(defun nixmacs-splash-quote ()
  "Return a random line from dashboard's footer messages, as Centaur shows."
  (or nixmacs-splash-quote
      (progn (require 'dashboard-widgets)
             (setq nixmacs-splash-quote (seq-random-elt dashboard-footer-messages)))))

(defun nixmacs-splash-draw ()
  "Draw the dashboard centered in the window showing it."
  (interactive)
  (with-current-buffer (get-buffer-create nixmacs-splash-buffer-name)
    (unless (derived-mode-p 'nixmacs-splash-mode)
      (nixmacs-splash-mode))
    (let* ((inhibit-read-only t)
           (window (get-buffer-window (current-buffer) t))
           (height (if window (window-body-height window) 24))
           (art (nixmacs-splash-art))
           (art-rows (length (cdr (aref art 0))))
           (rows (length nixmacs-splash-menu))
           (spaced-lines (+ 2 (* 2 rows) 1))
           (show-art (>= height (+ art-rows 1 (- spaced-lines (1- rows)))))
           (spaced (or (not show-art) (>= height (+ art-rows 1 spaced-lines))))
           (lines (+ spaced-lines (if spaced 0 (- 1 rows)) (if show-art (1+ art-rows) 0))))
      (buffer-disable-undo)
      (erase-buffer)
      (setq nixmacs-splash-art-start nil
            nixmacs-splash-row-line nil)
      (insert (make-string (max 0 (/ (- height lines) 2)) ?\n))
      (when show-art
        (let ((half (/ (string-width (cadr (aref art 0))) 2)))
          (setq nixmacs-splash-art-start (1+ (point)))
          (dotimes (_ art-rows)
            (insert (propertize " " 'display `(space :align-to (- center ,half)))
                    " \n")))
        (insert "\n"))
      (nixmacs-splash-insert-centered
       (concat (nerd-icons-mdicon "nf-md-format_quote_open" :face 'nixmacs-faded)
               (propertize (concat " " (nixmacs-splash-quote) " ") 'face 'nixmacs-faded)
               (nerd-icons-mdicon "nf-md-format_quote_close" :face 'nixmacs-faded)))
      (insert "\n")
      (dolist (entry nixmacs-splash-menu)
        (unless (or spaced (eq entry (car nixmacs-splash-menu)))
          (delete-char -1))
        (nixmacs-splash-insert-row entry)
        (insert "\n"))
      (nixmacs-splash-insert-centered (nixmacs-splash-footer))
      (unless (overlayp nixmacs-splash-row-overlay)
        (setq nixmacs-splash-row-overlay (make-overlay 1 1))
        (overlay-put nixmacs-splash-row-overlay 'face 'nixmacs-strong))
      (goto-char (point-min))
      (nixmacs-splash-follow)
      (when window (set-window-point window (point)))
      (when show-art
        (nixmacs-splash-show-frame)
        (nixmacs-splash-animate)))
    (current-buffer)))

(defun nixmacs-open-dashboard ()
  "Show the splash in a single window."
  (interactive)
  (when (length> (window-list-1) 1)
    (setq nixmacs-dashboard-recover-layout t)
    (delete-other-windows))
  (switch-to-buffer (get-buffer-create nixmacs-splash-buffer-name))
  (nixmacs-splash-shuffle)
  (nixmacs-splash-draw))

(defun nixmacs-real-buffer-p (buffer)
  "Return non-nil when BUFFER is one worth going back to from the splash."
  (and (not (equal (buffer-name buffer) nixmacs-splash-buffer-name))
       (or (buffer-file-name buffer)
           (not (string-match-p "\\`[ *]" (buffer-name buffer)))
           (with-current-buffer buffer (derived-mode-p 'ghostel-mode)))))

(defun nixmacs-kill-buffer ()
  "Kill this buffer; show the splash when no real buffer is left."
  (interactive)
  (kill-current-buffer)
  (unless (seq-some #'nixmacs-real-buffer-p (buffer-list))
    (nixmacs-open-dashboard)))

(defun nixmacs-quit-dashboard ()
  "Close the splash and bring back the previous layout.
Stay on the splash when there is no real buffer to go back to."
  (interactive)
  (when (seq-some #'nixmacs-real-buffer-p (buffer-list))
    (quit-window t)
    (if nixmacs-dashboard-recover-layout
        (progn (winner-undo)
               (setq nixmacs-dashboard-recover-layout nil))
      (unless (nixmacs-real-buffer-p (window-buffer))
        (switch-to-buffer (seq-find #'nixmacs-real-buffer-p (buffer-list)))))))

(keymap-global-set "<f2>" #'nixmacs-open-dashboard)

(defun nixmacs-splash-redraw (&rest _)
  "Draw the splash again when a window shows it."
  (when (get-buffer-window nixmacs-splash-buffer-name t)
    (nixmacs-splash-draw)))

(setq initial-buffer-choice #'nixmacs-splash-draw)
(add-hook 'window-size-change-functions #'nixmacs-splash-redraw)
(add-hook 'window-buffer-change-functions #'nixmacs-splash-redraw)
(add-hook 'server-after-make-frame-hook #'nixmacs-splash-redraw)
