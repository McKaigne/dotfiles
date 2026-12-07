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
  "<escape>" #'nixmacs-quit-dashboard)

(define-derived-mode nixmacs-splash-mode special-mode "Splash"
  "The NANO-style start page: a centered title and subtitle."
  (setq-local mode-line-format nil
              header-line-format nil
              cursor-type nil
              global-hl-line-mode nil))

(defun nixmacs-splash-draw ()
  "Draw the splash centered in the window showing it."
  (interactive)
  (with-current-buffer (get-buffer-create nixmacs-splash-buffer-name)
    (unless (derived-mode-p 'nixmacs-splash-mode)
      (nixmacs-splash-mode))
    (let* ((inhibit-read-only t)
           (window (get-buffer-window (current-buffer) t))
           (height (if window (window-body-height window) 24))
           (center (lambda (text face)
                     (insert (propertize " " 'display
                                         `(space :align-to (- center ,(/ (length text) 2.0))))
                             (propertize text 'face face)
                             "\n"))))
      (erase-buffer)
      (insert (make-string (max 0 (1- (/ height 2))) ?\n))
      (funcall center "Nixmacs" 'nixmacs-strong)
      (funcall center "Enjoy Programming & Writing" 'nixmacs-faded)
      (goto-char (point-min)))
    (current-buffer)))

(defun nixmacs-open-dashboard ()
  "Show the splash in a single window."
  (interactive)
  (when (length> (window-list-1) 1)
    (setq nixmacs-dashboard-recover-layout t)
    (delete-other-windows))
  (switch-to-buffer (get-buffer-create nixmacs-splash-buffer-name))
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
(add-hook 'server-after-make-frame-hook #'nixmacs-splash-redraw)
