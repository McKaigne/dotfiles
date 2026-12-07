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

(defun nixmacs-dashboard-init-info ()
  "Return the dashboard's startup line, naming Nixmacs."
  (string-replace "Emacs" "Nixmacs" (dashboard-init--info)))

(defun nixmacs-open-dashboard ()
  "Show the dashboard in a single window."
  (interactive)
  (when (length> (window-list-1) 1)
    (setq nixmacs-dashboard-recover-layout t)
    (delete-other-windows))
  (dashboard-open))

(defun nixmacs-real-buffer-p (buffer)
  "Return non-nil when BUFFER is one worth going back to from the dashboard."
  (and (not (equal (buffer-name buffer) dashboard-buffer-name))
       (or (buffer-file-name buffer)
           (not (string-match-p "\\`[ *]" (buffer-name buffer)))
           (with-current-buffer buffer (derived-mode-p 'ghostel-mode)))))

(defun nixmacs-kill-buffer ()
  "Kill this buffer; show the dashboard when no real buffer is left."
  (interactive)
  (kill-current-buffer)
  (unless (seq-some #'nixmacs-real-buffer-p (buffer-list))
    (nixmacs-open-dashboard)))

(defun nixmacs-quit-dashboard ()
  "Close the dashboard and bring back the previous layout.
Stay on the dashboard when there is no real buffer to go back to."
  (interactive)
  (when (seq-some #'nixmacs-real-buffer-p (buffer-list))
    (quit-window t)
    (if nixmacs-dashboard-recover-layout
        (progn (winner-undo)
               (setq nixmacs-dashboard-recover-layout nil))
      (unless (nixmacs-real-buffer-p (window-buffer))
        (switch-to-buffer (seq-find #'nixmacs-real-buffer-p (buffer-list)))))))

(use-package dashboard
  :demand t
  :bind (("<f2>" . nixmacs-open-dashboard)
         :map dashboard-mode-map
         ("H" . nixmacs-browse-homepage)
         ("O" . nixmacs-restore-session)
         ("S" . nixmacs-open-settings)
         ("U" . nixmacs-update-system)
         ("?" . nixmacs-open-keybindings)
         ("g" . dashboard-refresh-buffer)
         ("q" . nixmacs-quit-dashboard)
         ("<escape>" . nixmacs-quit-dashboard))
  :hook (dashboard-mode . (lambda () (setq-local global-hl-line-mode nil)))
  :custom
  (dashboard-banner-logo-title "Enjoy Programming & Writing")
  (dashboard-startup-banner (expand-file-name "splash.txt" nixmacs-config-directory))
  (dashboard-page-separator "\n\n")
  (dashboard-init-info #'nixmacs-dashboard-init-info)
  (dashboard-projects-backend 'project-el)
  (dashboard-path-style 'truncate-middle)
  (dashboard-path-max-length 60)
  (dashboard-center-content t)
  (dashboard-vertically-center-content t)
  (dashboard-show-shortcuts nil)
  (dashboard-items '((recents . 10) (bookmarks . 5) (projects . 5)))
  (dashboard-startupify-list '(dashboard-insert-banner
                               dashboard-insert-newline
                               dashboard-insert-banner-title
                               dashboard-insert-newline
                               dashboard-insert-navigator
                               dashboard-insert-newline
                               dashboard-insert-init-info
                               dashboard-insert-items))
  (dashboard-set-file-icons nil)
  (dashboard-set-heading-icons nil)
  :config
  (setq dashboard-navigator-buttons
        '((("" "Homepage" "Visit homepage (H)"
             (lambda (&rest _) (nixmacs-browse-homepage)))
            ("" "Restore" "Restore previous session (O)"
             (lambda (&rest _) (nixmacs-restore-session)))
            ("" "Settings" "Open this Nixmacs config (S)"
             (lambda (&rest _) (nixmacs-open-settings)))
            ("" "Update" "Rebuild the system: nh os switch (U)"
             (lambda (&rest _) (nixmacs-update-system)))
            ("" "Keys" "Key reference (?)"
             (lambda (&rest _) (nixmacs-open-keybindings)))))))

(defun nixmacs-dashboard-redraw (&rest _)
  "Draw the dashboard again, sized to a graphical window showing it."
  (when-let* ((buffer (get-buffer dashboard-buffer-name))
              (window (seq-find (lambda (window)
                                  (display-graphic-p (window-frame window)))
                                (get-buffer-window-list buffer nil t))))
    (with-selected-window window
      (dashboard-insert-startupify-lists t))))

(defun nixmacs-dashboard-buffer ()
  "Return the freshly drawn dashboard buffer."
  (dashboard-insert-startupify-lists t)
  (get-buffer dashboard-buffer-name))

(setq initial-buffer-choice #'nixmacs-dashboard-buffer)
(add-hook 'window-size-change-functions
          (lambda (frame)
            (when (get-buffer-window dashboard-buffer-name frame)
              (nixmacs-dashboard-redraw))))
(add-hook 'enable-theme-functions #'nixmacs-dashboard-redraw 95)
(add-hook 'server-after-make-frame-hook #'nixmacs-dashboard-redraw)
