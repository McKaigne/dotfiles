;;; completion.el -*- lexical-binding: t -*-

(setq enable-recursive-minibuffers t
      read-extended-command-predicate #'command-completion-default-include-p
      completion-ignore-case t
      read-buffer-completion-ignore-case t
      read-file-name-completion-ignore-case t
      tab-always-indent 'complete)

(use-package vertico
  :demand t
  :custom
  (vertico-cycle t)
  (vertico-count 14)
  :config
  (keymap-set vertico-map "<escape>" #'abort-minibuffers)
  (vertico-mode 1))

(defun nixmacs-prompt-marker ()
  "Put an accent marker before the minibuffer prompt."
  (overlay-put (make-overlay (point-min) (point-min)) 'before-string
               (propertize "› " 'face 'nixmacs-salient)))

(add-hook 'minibuffer-setup-hook #'nixmacs-prompt-marker)

(use-package vertico-directory
  :after vertico
  :bind (:map vertico-map
         ("RET" . vertico-directory-enter)
         ("DEL" . vertico-directory-delete-char)
         ("M-DEL" . vertico-directory-delete-word))
  :hook (rfn-eshadow-update-overlay . vertico-directory-tidy))

(use-package vertico-repeat
  :after vertico
  :hook (minibuffer-setup . vertico-repeat-save))

(use-package orderless
  :demand t
  :custom
  (completion-styles '(orderless basic))
  (completion-category-defaults nil)
  (completion-category-overrides '((file (styles partial-completion))
                                   (eglot (styles orderless))
                                   (eglot-capf (styles orderless)))))

(use-package marginalia
  :demand t
  :config
  (marginalia-mode 1))

(use-package nerd-icons-completion
  :after marginalia
  :demand t
  :hook (marginalia-mode . nerd-icons-completion-marginalia-setup)
  :config
  (nerd-icons-completion-mode 1))

(use-package consult
  :demand t
  :custom
  (consult-narrow-key "<")
  (xref-show-xrefs-function #'consult-xref)
  (xref-show-definitions-function #'consult-xref)
  (register-preview-function #'consult-register-format)
  :config
  (advice-add #'register-preview :override #'consult-register-window)
  (consult-customize consult-ripgrep consult-git-grep consult-grep
                     consult-bookmark consult-recent-file
                     :preview-key '(:debounce 0.3 any)))

(use-package embark
  :demand t)

(use-package consult-dir
  :bind (:map minibuffer-local-map
         ("C-x C-d" . consult-dir)
         ("C-x C-j" . consult-dir-jump-file)))

(use-package embark-consult
  :after (embark consult)
  :hook (embark-collect-mode . consult-preview-at-point-mode))

(use-package corfu
  :demand t
  :custom
  (corfu-auto t)
  (corfu-auto-delay 0.2)
  (corfu-auto-prefix 2)
  (corfu-cycle t)
  (corfu-preselect 'prompt)
  (corfu-left-margin-width 1.0)
  (corfu-right-margin-width 1.0)
  (corfu-bar-width 0.3)
  (corfu-min-width 24)
  (corfu-max-width 80)
  :config
  (keymap-set corfu-map "<escape>" #'nixmacs-escape-insert)
  (global-corfu-mode 1))

(use-package corfu-popupinfo
  :after corfu
  :demand t
  :config
  (corfu-popupinfo-mode 1))

(use-package nerd-icons-corfu
  :after corfu
  :demand t
  :config
  (add-to-list 'corfu-margin-formatters #'nixmacs-corfu-badge-formatter))

(defun nixmacs-face-color (face)
  "Return the foreground color FACE gives, following anonymous faces and inheritance."
  (cond ((null face) nil)
        ((symbolp face) (face-foreground face nil t))
        ((keywordp (car face))
         (or (plist-get face :foreground) (nixmacs-face-color (plist-get face :inherit))))
        (t (seq-some #'nixmacs-face-color face))))

(defun nixmacs-corfu-badge-formatter (metadata)
  "Draw `nerd-icons-corfu' kind icons for METADATA on a tinted badge."
  (require 'color)
  (when-let* ((format (nerd-icons-corfu-formatter metadata)))
    (lambda (candidate)
      (let* ((icon (funcall format candidate))
             (color (seq-some (lambda (i)
                                (nixmacs-face-color (get-text-property i 'face icon)))
                              (number-sequence 0 (max 0 (1- (length icon)))))))
        (if (not (and color (color-defined-p color)))
            icon
          (let ((icon (copy-sequence icon))
                (tint (apply #'color-rgb-to-hex
                             (append (cl-mapcar (lambda (a b) (+ (* 0.22 a) (* 0.78 b)))
                                                (color-name-to-rgb color)
                                                (color-name-to-rgb
                                                 (face-background 'corfu-default nil t)))
                                     '(2)))))
            (add-face-text-property 0 (length icon) `(:background ,tint) t icon)
            icon))))))

(use-package completion-preview
  :hook ((prog-mode text-mode) . completion-preview-mode)
  :custom
  (completion-preview-minimum-symbol-length 2))

(use-package cape
  :demand t
  :config
  (add-hook 'completion-at-point-functions #'cape-file)
  (add-hook 'completion-at-point-functions #'cape-dabbrev 90))

(use-package yasnippet
  :demand t
  :config
  (yas-global-mode 1))

(defun nixmacs-mini-frame-parameters ()
  "Float the minibuffer at the top center, opaque in the dim Modus shade."
  `((top . 64) (left . 0.5) (width . 0.6) (height . 1)
    (background-color . ,(modus-themes-get-color-value 'bg-dim))
    (alpha-background . 100)
    (internal-border-width . 12)
    (child-frame-border-width . 1)
    (no-accept-focus . nil)))

(use-package mini-frame
  :custom
  (mini-frame-show-parameters #'nixmacs-mini-frame-parameters)
  (mini-frame-resize t)
  (mini-frame-resize-max-height 16)
  (mini-frame-detach-on-hide nil)
  (mini-frame-internal-border-color nil)
  :config
  (face-spec-set 'child-frame-border
                 `((t :background ,(modus-themes-get-color-value 'border)))
                 'face-override-spec)
  (mini-frame-mode 1))

(defun nixmacs-mini-frame-refocus (read &rest args)
  "Call READ with ARGS, then hand the keyboard back to the frame under the prompt.
On pgtk, focusing a top-level frame only presents its window, so the
hidden mini-frame kept GTK's focus and every key press was lost."
  (unwind-protect (apply read args)
    (when (and (frame-live-p mini-frame-selected-frame)
               (display-graphic-p mini-frame-selected-frame)
               (not (and (frame-live-p mini-frame-frame)
                         (frame-visible-p mini-frame-frame))))
      (x-focus-frame mini-frame-selected-frame t))))
(advice-add 'mini-frame-read-from-minibuffer :around #'nixmacs-mini-frame-refocus)
