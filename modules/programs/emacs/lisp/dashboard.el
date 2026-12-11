;;; dashboard.el -*- lexical-binding: t -*-

(defvar deus-homepage "https://github.com/McKaigne/dotfiles")
(defvar deus-dashboard-recover-layout nil)

(defun deus-browse-homepage ()
  "Visit the dotfiles repository."
  (interactive)
  (browse-url deus-homepage))

(defun deus-restore-session ()
  "Restore the last saved desktop session."
  (interactive)
  (deus-quit-dashboard)
  (desktop-read))

(defun deus-open-settings ()
  "Open this Emacs config's source in the system flake."
  (interactive)
  (deus-quit-dashboard)
  (dired deus-config-source))

(defun deus-update-system ()
  "Rebuild and switch the system in a terminal."
  (interactive)
  (ghostel)
  (ghostel-send-string "git -C /etc/nixos add -A && nh os switch\n"))

(defun deus-open-keybindings ()
  "Open the key reference in another window."
  (interactive)
  (unless (file-readable-p deus-keybindings-file)
    (user-error "Key reference is missing: %s" deus-keybindings-file))
  (pop-to-buffer (find-file-noselect deus-keybindings-file) t)
  (setq buffer-read-only t)
  (goto-char (point-min)))

(defvar deus-splash-buffer-name "*splash*")

(defvar-keymap deus-splash-mode-map
  :parent special-mode-map
  "H" #'deus-browse-homepage
  "O" #'deus-restore-session
  "S" #'deus-open-settings
  "U" #'deus-update-system
  "?" #'deus-open-keybindings
  "g" #'deus-splash-draw
  "q" #'deus-quit-dashboard
  "<escape>" #'deus-quit-dashboard
  "<wheel-up>" #'ignore
  "<wheel-down>" #'ignore
  "<mouse-4>" #'ignore
  "<mouse-5>" #'ignore
  "<remap> <scroll-up-command>" #'ignore
  "<remap> <scroll-down-command>" #'ignore)

(defun deus-splash-pin (window _start)
  "Keep the splash in WINDOW at its top: it is sized to fit, so it never scrolls."
  (unless (and (= (window-start window) (point-min)) (zerop (window-vscroll window t)))
    (set-window-vscroll window 0 t)
    (set-window-start window (point-min) t)))

(define-derived-mode deus-splash-mode special-mode "Splash"
  "The start page: animated art, the title, a menu and the startup time."
  (setq-local mode-line-format nil
              header-line-format nil
              cursor-type nil
              global-hl-line-mode nil
              scroll-margin 0
              line-spacing 0)
  (face-remap-add-relative 'default :family deus-font)
  (add-hook 'window-scroll-functions #'deus-splash-pin nil t)
  (add-hook 'post-command-hook #'deus-splash-follow nil t))

(defvar deus-splash-menu
  '(("nf-md-file_find_outline" "Find file" "SPC SPC" deus-find-file-dwim)
    ("nf-md-history" "Recent files" "SPC r" consult-recent-file)
    ("nf-md-magnify" "Search project" "SPC /" deus-search-project)
    ("nf-md-folder_multiple_outline" "Projects" "SPC p s" project-switch-project)
    ("nf-md-restore" "Restore session" "SPC q l" deus-restore-session)))

(defvar deus-splash-width 44)
(defvar deus-splash-art nil)
(defvar deus-splash-arts (make-hash-table :test #'equal))
(defvar deus-splash-art-paddings (make-hash-table :test #'eq :weakness 'key))
(defvar deus-splash-frame 0)
(defvar deus-splash-timer nil)
(defvar-local deus-splash-art-start nil)
(defvar-local deus-splash-row-overlay nil)
(defvar-local deus-splash-row-line nil)

(defun deus-splash-art ()
  "Return the deus-splash as a vector of (DELAY . ROWS) frames.
Pick one of the splashes at random when none is chosen."
  (or deus-splash-art
      (let ((file (seq-random-elt (directory-files deus-splash-directory t "\\.eld\\'"))))
        (setq deus-splash-frame 0
              deus-splash-art
              (with-memoization (gethash file deus-splash-arts)
                (with-temp-buffer
                  (let ((coding-system-for-read 'utf-8))
                    (insert-file-contents file))
                  (vconcat
                   (mapcar (lambda (frame)
                             (cons (car frame)
                                   (mapcar (lambda (runs)
                                             (mapconcat (lambda (run)
                                                          (propertize (car run) 'face
                                                                      `(:family "DejaVu Sans" :foreground ,(cdr run))))
                                                        runs))
                                           (cdr frame))))
                           (read (current-buffer))))))))))

(defun deus-splash-art-padding (art)
  "Return (TOP . BOTTOM) minimum leading and trailing blank Braille rows in ART."
  (with-memoization (gethash art deus-splash-art-paddings)
    (let ((top most-positive-fixnum)
          (bot most-positive-fixnum)
          (blank "\\`\u2800*\\'"))
      (dotimes (i (length art))
        (let* ((rows (cdr (aref art i)))
               (n (length rows))
               (lead 0)
               (trail 0))
          (while (and (< lead n) (string-match-p blank (nth lead rows)))
            (setq lead (1+ lead)))
          (while (and (< trail n) (string-match-p blank (nth (- n 1 trail) rows)))
            (setq trail (1+ trail)))
          (setq top (min top lead)
                bot (min bot trail))))
      (cons top bot))))

(defun deus-splash-shuffle ()
  "Choose a new splash for the next draw."
  (setq deus-splash-art nil))

(defun deus-splash-show-frame ()
  "Paint the current art frame into the splash."
  (when-let* ((buffer (get-buffer deus-splash-buffer-name)))
    (with-current-buffer buffer
      (when deus-splash-art-start
        (with-silent-modifications
          (let ((position deus-splash-art-start))
            (dolist (row (cdr (aref (deus-splash-art) deus-splash-frame)))
              (put-text-property position (1+ position) 'display row)
              (setq position (+ position 3)))))))))

(defun deus-splash-visible-p ()
  "Return non-nil when `*splash*' is visible on a real GUI or TTY frame."
  (seq-some (lambda (win)
              (let ((frame (window-frame win)))
                (and (frame-visible-p frame)
                     (not (equal (terminal-name (frame-terminal frame))
                                 "initial_terminal")))))
            (get-buffer-window-list deus-splash-buffer-name nil 'visible)))

(defun deus-splash-tick ()
  "Show the next art frame while the splash is on a real visible frame."
  (setq deus-splash-timer nil)
  (when (and (buffer-local-value 'deus-splash-art-start
                                 (get-buffer-create deus-splash-buffer-name))
             (deus-splash-visible-p))
    (setq deus-splash-frame (% (1+ deus-splash-frame) (length (deus-splash-art))))
    (deus-splash-show-frame)
    (deus-splash-animate)))

(defun deus-splash-animate ()
  "Schedule the next art frame unless one is already due."
  (unless deus-splash-timer
    (setq deus-splash-timer
          (run-at-time (/ (car (aref (deus-splash-art) deus-splash-frame)) 1000.0)
                       nil #'deus-splash-tick))))

(defun deus-splash-rows ()
  "Return the start of every menu row in the splash."
  (let (rows (position (point-min)))
    (while (setq position (text-property-not-all position (point-max) 'deus-action nil))
      (push position rows)
      (setq position (or (text-property-any position (point-max) 'deus-action nil)
                         (point-max))))
    (nreverse rows)))

(defun deus-splash-follow ()
  "Keep point on a menu row and brighten its icon and label."
  (when-let* ((rows (mapcar (lambda (start) (cons (line-number-at-pos start) start))
                             (deus-splash-rows))))
    (let* ((line (line-number-at-pos))
           (last deus-splash-row-line)
           (row (or (and last (> line last)
                         (cdr (seq-find (lambda (row) (>= (car row) line)) rows)))
                    (and last (< line last)
                         (cdr (seq-find (lambda (row) (<= (car row) line)) (reverse rows))))
                    (cdar (sort rows :key (lambda (row) (abs (- (car row) line))))))))
      (goto-char row)
      (setq cursor-type nil
            deus-splash-row-line (line-number-at-pos row))
      (move-overlay deus-splash-row-overlay row
                    (or (text-property-any row (line-end-position) 'deus-key t)
                        (line-end-position))))))

(defun deus-splash-run ()
  "Run the menu row at point."
  (interactive)
  (when-let* ((action (get-text-property (point) 'deus-action)))
    (call-interactively action)))

(keymap-set deus-splash-mode-map "RET" #'deus-splash-run)

(defun deus-splash-insert-centered (text &optional window)
  "Insert TEXT as one line centered in WINDOW (pixel-exact on GUI frames)."
  (if (and window (display-graphic-p (window-frame window)))
      (let* ((pad-pos (point))
             (_ (insert " "))
             (text-start (point))
             (_ (insert text))
             (text-end (point))
             (_ (insert "\n"))
             (text-px (car (window-text-pixel-size window text-start text-end)))
             (pad-px (max 0 (/ (- (window-body-width window t) text-px) 2))))
        (put-text-property pad-pos (1+ pad-pos) 'display `(space :align-to (,pad-px))))
    (insert (propertize " " 'display `(space :align-to (- center ,(/ (string-width text) 2.0))))
            text
            "\n")))

(defun deus-splash-insert-row (entry)
  "Insert the menu row for ENTRY: (ICON LABEL KEY COMMAND)."
  (pcase-let ((`(,icon ,label ,key ,command) entry)
              (half (/ deus-splash-width 2)))
    (insert (propertize " " 'display `(space :align-to (- center ,half)))
            (propertize
             (concat " " (nerd-icons-mdicon icon :face 'deus-faded) "  " label
                     (propertize (concat (propertize " " 'display
                                                     `(space :align-to (+ center ,(- half (length key) 1))))
                                         (propertize key 'face `(:foreground ,(modus-themes-get-color-value 'keybind t)))
                                         " ")
                                 'deus-key t))
             'deus-action command)
            "\n")))

(defun deus-splash-package-count ()
  "Return the number of installed packages (`package-alist' or Nix ELPA dirs)."
  (if (bound-and-true-p package-alist)
      (length package-alist)
    (let (seen)
      (dolist (dir load-path (length seen))
        (when (string-match "/share/emacs/site-lisp/elpa/\\([^/]+\\)/?\\'" dir)
          (let ((pkg (match-string 1 dir)))
            (unless (member pkg seen)
              (push pkg seen))))))))

(defun deus-splash-footer ()
  "Return the startup summary: package count and init time, numbers in violet."
  (let ((number (lambda (n)
                  (propertize (number-to-string n) 'face
                              `(:foreground ,(modus-themes-get-color-value 'magenta-cooler))))))
    (concat (nerd-icons-mdicon "nf-md-lightning_bolt" :face 'deus-faded)
            (propertize " Loaded " 'face 'deus-faded)
            (funcall number (deus-splash-package-count))
            (propertize " packages in " 'face 'deus-faded)
            (funcall number
                     (round (* 1000 (float-time (time-subtract (or after-init-time (current-time))
                                                               before-init-time)))))
            (propertize " ms" 'face 'deus-faded))))

(defun deus-splash-quote ()
  "Return the DeusEmachina dashboard greeting."
  "Welcome to DeusEmachina.")

(defun deus-splash-draw ()
  "Draw the dashboard centered in the window showing it."
  (interactive)
  (with-current-buffer (get-buffer-create deus-splash-buffer-name)
    (unless (derived-mode-p 'deus-splash-mode)
      (deus-splash-mode))
    (let* ((inhibit-read-only t)
           (window (get-buffer-window (current-buffer) t))
           (gui (and window (display-graphic-p (window-frame window))))
           (height (if window (window-body-height window) 24))
           (art (deus-splash-art))
           (art-rows (length (cdr (aref art 0))))
           (rows (length deus-splash-menu))
           (spaced-lines (+ 2 (* 2 rows) 1))
           (show-art (>= height (+ art-rows 1 (- spaced-lines (1- rows)))))
           (spaced (or (not show-art) (>= height (+ art-rows 1 spaced-lines))))
           (lines (+ spaced-lines (if spaced 0 (- 1 rows)) (if show-art (1+ art-rows) 0))))
      (buffer-disable-undo)
      (erase-buffer)
      (setq deus-splash-art-start nil
            deus-splash-row-line nil)
      (unless gui
        (insert (make-string (max 0 (/ (- height lines) 2)) ?\n)))
      (when show-art
        (let ((half (/ (string-width (cadr (aref art 0))) 2)))
          (setq deus-splash-art-start (1+ (point)))
          (dotimes (_ art-rows)
            (insert (if gui " "
                      (propertize " " 'display `(space :align-to (- center ,half))))
                    " \n")))
        (insert "\n"))
      (deus-splash-insert-centered
       (propertize (deus-splash-quote) 'face 'deus-faded) window)
      (insert "\n")
      (dolist (entry deus-splash-menu)
        (unless (or spaced (eq entry (car deus-splash-menu)))
          (delete-char -1))
        (deus-splash-insert-row entry)
        (insert "\n"))
      (deus-splash-insert-centered (deus-splash-footer) window)
      (when show-art
        (deus-splash-show-frame))
      (when gui
        (let ((row-h (frame-char-height (window-frame window))))
          (when show-art
            (let* ((art-size (window-text-pixel-size window deus-splash-art-start
                                                     (1+ deus-splash-art-start)))
                   (art-px (car art-size))
                   (art-x (max 0 (/ (- (window-body-width window t) art-px) 2))))
              (setq row-h (max (cdr art-size) row-h))
              (dotimes (i art-rows)
                (let ((indent-pos (+ deus-splash-art-start -1 (* 3 i))))
                  (put-text-property indent-pos (1+ indent-pos)
                                     'display `(space :align-to (,art-x)))))))
          (let* ((content-h (cdr (window-text-pixel-size window (point-min) (point-max))))
                 (visual-shift (if show-art
                                   (pcase-let ((`(,top-b . ,bot-b) (deus-splash-art-padding art)))
                                     (/ (* (- top-b bot-b) row-h) 2))
                                 0))
                 (top-px (max 0 (- (/ (- (window-body-height window t) content-h) 2)
                                   visual-shift))))
            (when (> top-px 1)
              (goto-char (point-min))
              (insert (propertize " " 'display `(space :width (0) :height (,(1- top-px)) :ascent 100))
                      (propertize "\n" 'face '(:height 1)))
              (when deus-splash-art-start
                (setq deus-splash-art-start (+ deus-splash-art-start 2)))))))
      (unless (overlayp deus-splash-row-overlay)
        (setq deus-splash-row-overlay (make-overlay 1 1)))
      (overlay-put deus-splash-row-overlay 'face
                   `(:family ,deus-font :weight semibold
                     :foreground ,(or (face-foreground 'default nil t) "#ffffff")))
      (goto-char (point-min))
      (deus-splash-follow)
      (when window (set-window-point window (point)))
      (when (and show-art (deus-splash-visible-p))
        (deus-splash-animate)))
    (current-buffer)))

(defun deus-open-dashboard ()
  "Show the splash in a single window."
  (interactive)
  (when (length> (window-list-1) 1)
    (setq deus-dashboard-recover-layout t)
    (delete-other-windows))
  (switch-to-buffer (get-buffer-create deus-splash-buffer-name))
  (deus-splash-shuffle)
  (deus-splash-draw))

(defun deus-real-buffer-p (buffer)
  "Return non-nil when BUFFER is one worth going back to from the splash."
  (and (not (equal (buffer-name buffer) deus-splash-buffer-name))
       (or (buffer-file-name buffer)
           (not (string-match-p "\\`[ *]" (buffer-name buffer)))
           (with-current-buffer buffer (derived-mode-p 'ghostel-mode)))))

(defun deus-kill-buffer ()
  "Kill this buffer; show the splash when no real buffer is left."
  (interactive)
  (kill-current-buffer)
  (unless (seq-some #'deus-real-buffer-p (buffer-list))
    (deus-open-dashboard)))

(defun deus-quit-dashboard ()
  "Close the splash and bring back the previous layout.
Stay on the splash when there is no real buffer to go back to."
  (interactive)
  (when (seq-some #'deus-real-buffer-p (buffer-list))
    (quit-window t)
    (if deus-dashboard-recover-layout
        (progn (winner-undo)
               (setq deus-dashboard-recover-layout nil))
      (unless (deus-real-buffer-p (window-buffer))
        (switch-to-buffer (seq-find #'deus-real-buffer-p (buffer-list)))))))

(keymap-global-set "<f2>" #'deus-open-dashboard)

(defun deus-splash-redraw (&rest _)
  "Draw the splash again when a window shows it."
  (when (get-buffer-window deus-splash-buffer-name t)
    (deus-splash-draw)))

(setq initial-buffer-choice #'deus-splash-draw)
(add-hook 'window-size-change-functions #'deus-splash-redraw)
(add-hook 'window-buffer-change-functions #'deus-splash-redraw)
(add-hook 'server-after-make-frame-hook #'deus-splash-redraw)
