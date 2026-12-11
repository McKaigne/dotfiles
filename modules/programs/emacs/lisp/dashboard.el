;;; dashboard.el -*- lexical-binding: t -*-

(defvar my-homepage "https://github.com/McKaigne/dotfiles")
(defvar my-dashboard-recover-layout nil)

(defun my-browse-homepage ()
  "Visit the dotfiles repository."
  (interactive)
  (browse-url my-homepage))

(defun my-restore-session ()
  "Restore the last saved desktop session."
  (interactive)
  (my-quit-dashboard)
  (desktop-read))

(defun my-open-settings ()
  "Open this Emacs config's source in the system flake."
  (interactive)
  (my-quit-dashboard)
  (dired my-config-source))

(defun my-update-system ()
  "Rebuild and switch the system in a terminal."
  (interactive)
  (ghostel)
  (ghostel-send-string "git -C /etc/nixos add -A && nh os switch\n"))

(defun my-open-keybindings ()
  "Open the key reference in another window."
  (interactive)
  (unless (file-readable-p my-keybindings-file)
    (user-error "Key reference is missing: %s" my-keybindings-file))
  (pop-to-buffer (find-file-noselect my-keybindings-file) t)
  (setq buffer-read-only t)
  (goto-char (point-min)))

(defvar my-splash-buffer-name "*splash*")

(defvar-keymap my-splash-mode-map
  :parent special-mode-map
  "H" #'my-browse-homepage
  "O" #'my-restore-session
  "S" #'my-open-settings
  "U" #'my-update-system
  "?" #'my-open-keybindings
  "g" #'my-splash-draw
  "q" #'my-quit-dashboard
  "<escape>" #'my-quit-dashboard
  "<wheel-up>" #'ignore
  "<wheel-down>" #'ignore
  "<mouse-4>" #'ignore
  "<mouse-5>" #'ignore
  "<remap> <scroll-up-command>" #'ignore
  "<remap> <scroll-down-command>" #'ignore)

(defun my-splash-pin (window _start)
  "Keep the splash in WINDOW at its top: it is sized to fit, so it never scrolls."
  (unless (and (= (window-start window) (point-min)) (zerop (window-vscroll window t)))
    (set-window-vscroll window 0 t)
    (set-window-start window (point-min) t)))

(define-derived-mode my-splash-mode special-mode "Splash"
  "The start page: static transparent SVG banner, greeting, menu, and startup time."
  (setq-local mode-line-format nil
              header-line-format nil
              cursor-type nil
              global-hl-line-mode nil
              scroll-margin 0
              line-spacing 0)
  (display-line-numbers-mode -1)
  (face-remap-add-relative 'default :family my-font)
  (add-hook 'window-scroll-functions #'my-splash-pin nil t)
  (add-hook 'post-command-hook #'my-splash-follow nil t))

(defvar my-splash-menu
  '(("nf-md-file_find_outline" "Find file" "SPC SPC" my-find-file-dwim)
    ("nf-md-history" "Recent files" "SPC r" consult-recent-file)
    ("nf-md-magnify" "Search project" "SPC /" my-search-project)
    ("nf-md-folder_multiple_outline" "Projects" "SPC p s" project-switch-project)
    ("nf-md-restore" "Restore session" "SPC q l" my-restore-session)))

(defvar my-splash-width 44)
(defvar my-splash-banner-image nil)
(defvar-local my-splash-row-overlay nil)
(defvar-local my-splash-row-line nil)

(defun my-splash-banner-image ()
  "Return the cached transparent SVG banner image for GUI frames, or nil."
  (when (and (boundp 'my-dashboard-banner)
             (stringp my-dashboard-banner)
             (file-readable-p my-dashboard-banner)
             (image-type-available-p 'svg))
    (or my-splash-banner-image
        (setq my-splash-banner-image
              (create-image my-dashboard-banner 'svg nil
                            :max-height 180
                            :ascent 'center
                            :mask 'heuristic)))))

(defun my-splash-rows ()
  "Return the start of every menu row in the splash."
  (let (rows (position (point-min)))
    (while (setq position (text-property-not-all position (point-max) 'my-action nil))
      (push position rows)
      (setq position (or (text-property-any position (point-max) 'my-action nil)
                         (point-max))))
    (nreverse rows)))

(defun my-splash-follow ()
  "Keep point on a menu row and brighten its icon and label."
  (when-let* ((rows (mapcar (lambda (start) (cons (line-number-at-pos start) start))
                             (my-splash-rows))))
    (let* ((line (line-number-at-pos))
           (last my-splash-row-line)
           (row (or (and last (> line last)
                         (cdr (seq-find (lambda (row) (>= (car row) line)) rows)))
                    (and last (< line last)
                         (cdr (seq-find (lambda (row) (<= (car row) line)) (reverse rows))))
                    (cdar (sort rows :key (lambda (row) (abs (- (car row) line))))))))
      (goto-char row)
      (setq cursor-type nil
            my-splash-row-line (line-number-at-pos row))
      (move-overlay my-splash-row-overlay row
                    (or (text-property-any row (line-end-position) 'my-key t)
                        (line-end-position))))))

(defun my-splash-run ()
  "Run the menu row at point."
  (interactive)
  (when-let* ((action (get-text-property (point) 'my-action)))
    (call-interactively action)))

(keymap-set my-splash-mode-map "RET" #'my-splash-run)

(defun my-splash-insert-centered (text &optional window)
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

(defun my-splash-insert-row (entry)
  "Insert the menu row for ENTRY: (ICON LABEL KEY COMMAND)."
  (pcase-let ((`(,icon ,label ,key ,command) entry)
              (half (/ my-splash-width 2)))
    (insert (propertize " " 'display `(space :align-to (- center ,half)))
            (propertize
             (concat " " (nerd-icons-mdicon icon :face 'my-faded) "  " label
                     (propertize (concat (propertize " " 'display
                                                     `(space :align-to (+ center ,(- half (length key) 1))))
                                         (propertize key 'face `(:foreground ,(modus-themes-get-color-value 'keybind t)))
                                         " ")
                                 'my-key t))
             'my-action command)
            "\n")))

(defun my-splash-package-count ()
  "Return the number of installed packages (`package-alist' or Nix ELPA dirs)."
  (if (bound-and-true-p package-alist)
      (length package-alist)
    (let (seen)
      (dolist (dir load-path (length seen))
        (when (string-match "/share/emacs/site-lisp/elpa/\\([^/]+\\)/?\\'" dir)
          (let ((pkg (match-string 1 dir)))
            (unless (member pkg seen)
              (push pkg seen))))))))

(defun my-splash-footer ()
  "Return the startup summary: package count and init time, numbers in violet."
  (let ((number (lambda (n)
                  (propertize (number-to-string n) 'face
                              `(:foreground ,(modus-themes-get-color-value 'magenta-cooler))))))
    (concat (nerd-icons-mdicon "nf-md-lightning_bolt" :face 'my-faded)
            (propertize " Loaded " 'face 'my-faded)
            (funcall number (my-splash-package-count))
            (propertize " packages in " 'face 'my-faded)
            (funcall number
                     (round (* 1000 (float-time (time-subtract (or after-init-time (current-time))
                                                               before-init-time)))))
            (propertize " ms" 'face 'my-faded))))

(defun my-splash-quote ()
  "Return the dashboard greeting."
  "Welcome to Visual Studio Code.")

(defun my-splash-draw ()
  "Draw the dashboard centered in the window showing it."
  (interactive)
  (with-current-buffer (get-buffer-create my-splash-buffer-name)
    (unless (derived-mode-p 'my-splash-mode)
      (my-splash-mode))
    (let* ((inhibit-read-only t)
           (window (get-buffer-window (current-buffer) t))
           (gui (and window (display-graphic-p (window-frame window))))
           (img (and gui (>= (window-body-height window t) 420) (my-splash-banner-image)))
           (height (if window (window-body-height window) 24))
           (rows (length my-splash-menu))
           (spaced-lines (+ 2 (* 2 rows) 1))
           (spaced (or gui (>= height (+ spaced-lines 4))))
           (lines (+ spaced-lines (if spaced 0 (- 1 rows)))))
      (buffer-disable-undo)
      (erase-buffer)
      (setq my-splash-row-line nil)
      (unless gui
        (insert (make-string (max 0 (/ (- height lines) 2)) ?\n)))
      (when img
        (let* ((img-w (car (image-size img t)))
               (img-x (max 0 (/ (- (window-body-width window t) img-w) 2))))
          (insert (propertize " " 'display `(space :align-to (,img-x)))
                  (propertize " " 'display img)
                  "\n\n")))
      (my-splash-insert-centered
       (propertize (my-splash-quote) 'face 'my-faded) window)
      (insert "\n")
      (dolist (entry my-splash-menu)
        (unless (or spaced (eq entry (car my-splash-menu)))
          (delete-char -1))
        (my-splash-insert-row entry)
        (insert "\n"))
      (my-splash-insert-centered (my-splash-footer) window)
      (when gui
        (let* ((content-h (cdr (window-text-pixel-size window (point-min) (point-max))))
               (top-px (max 0 (/ (- (window-body-height window t) content-h) 2))))
          (when (> top-px 1)
            (goto-char (point-min))
            (insert (propertize " " 'display `(space :width (0) :height (,(1- top-px)) :ascent 100))
                    (propertize "\n" 'face '(:height 1))))))
      (unless (overlayp my-splash-row-overlay)
        (setq my-splash-row-overlay (make-overlay 1 1)))
      (overlay-put my-splash-row-overlay 'face
                   `(:family ,my-font :weight semibold
                     :foreground ,(or (face-foreground 'default nil t) "#ffffff")))
      (goto-char (point-min))
      (my-splash-follow)
      (when window (set-window-point window (point))))
    (current-buffer)))

(defun my-open-dashboard ()
  "Show the splash in a single window."
  (interactive)
  (when (length> (window-list-1) 1)
    (setq my-dashboard-recover-layout t)
    (delete-other-windows))
  (switch-to-buffer (get-buffer-create my-splash-buffer-name))
  (my-splash-draw))

(defun my-real-buffer-p (buffer)
  "Return non-nil when BUFFER is one worth going back to from the splash."
  (and (not (equal (buffer-name buffer) my-splash-buffer-name))
       (or (buffer-file-name buffer)
           (not (string-match-p "\\`[ *]" (buffer-name buffer)))
           (with-current-buffer buffer (derived-mode-p 'ghostel-mode)))))

(defun my-kill-buffer ()
  "Kill this buffer; show the splash when no real buffer is left."
  (interactive)
  (kill-current-buffer)
  (unless (seq-some #'my-real-buffer-p (buffer-list))
    (my-open-dashboard)))

(defun my-quit-dashboard ()
  "Close the splash and bring back the previous layout.
Stay on the splash when there is no real buffer to go back to."
  (interactive)
  (when (seq-some #'my-real-buffer-p (buffer-list))
    (quit-window t)
    (if my-dashboard-recover-layout
        (progn (winner-undo)
               (setq my-dashboard-recover-layout nil))
      (unless (my-real-buffer-p (window-buffer))
        (switch-to-buffer (seq-find #'my-real-buffer-p (buffer-list)))))))

(keymap-global-set "<f2>" #'my-open-dashboard)

(defun my-splash-redraw (&rest _)
  "Draw the splash again when a window shows it."
  (when (get-buffer-window my-splash-buffer-name t)
    (my-splash-draw)))

(setq initial-buffer-choice #'my-splash-draw)
(add-hook 'window-size-change-functions #'my-splash-redraw)
(add-hook 'window-buffer-change-functions #'my-splash-redraw)
(add-hook 'server-after-make-frame-hook #'my-splash-redraw)
