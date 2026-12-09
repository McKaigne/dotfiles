;;; completion.el -*- lexical-binding: t -*-

(setq enable-recursive-minibuffers t
      read-extended-command-predicate #'command-completion-default-include-p
      completion-ignore-case t
      read-buffer-completion-ignore-case t
      read-file-name-completion-ignore-case t
      tab-always-indent 'complete
      text-mode-ispell-word-completion nil)

(use-package vertico
  :demand t
  :custom
  (vertico-cycle t)
  (vertico-count 14)
  :config
  (keymap-set vertico-map "<escape>" #'abort-minibuffers)
  (vertico-mode 1))

(defun deus-prompt-marker ()
  "Put an accent marker before the minibuffer prompt."
  (overlay-put (make-overlay (point-min) (point-min)) 'before-string
               (propertize "› " 'face 'deus-salient)))

(add-hook 'minibuffer-setup-hook #'deus-prompt-marker)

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
  (corfu-count 12)
  (corfu-scroll-margin 4)
  (corfu-cycle t)
  (corfu-preselect 'valid)
  (corfu-preview-current nil)
  (corfu-on-exact-match nil)
  (global-corfu-modes '((not erc-mode circe-mode help-mode gud-mode) t))
  :config
  (keymap-set corfu-map "<escape>" #'deus-escape-insert)
  (defun deus-corfu-move-to-minibuffer ()
    "Move the active Corfu completion list into the minibuffer."
    (interactive)
    (pcase completion-in-region--data
      (`(,beg ,end ,table ,pred ,extras)
       (let ((completion-extra-properties extras)
             completion-cycle-threshold completion-cycling)
         (consult-completion-in-region beg end table pred)))))
  (keymap-set corfu-map "M-m" #'deus-corfu-move-to-minibuffer)
  (add-to-list 'corfu-continue-commands #'deus-corfu-move-to-minibuffer)
  (add-hook 'before-save-hook #'corfu-quit)
  (setq corfu--gtk-resize-child-frames 'resize-mode)
  (setf (alist-get 'inhibit-double-buffering corfu--frame-parameters) nil
        (alist-get 'alpha-background corfu--frame-parameters) deus-glass
        (alist-get 'child-frame-border-width corfu--frame-parameters) 1)
  (global-corfu-mode 1))

(use-package corfu-history
  :after corfu
  :demand t
  :config
  (corfu-history-mode 1)
  (with-eval-after-load 'savehist
    (add-to-list 'savehist-additional-variables 'corfu-history)))

(use-package corfu-popupinfo
  :after corfu
  :demand t
  :custom
  (corfu-popupinfo-delay '(0.4 . 0.2))
  (corfu-popupinfo-max-width 60)
  (corfu-popupinfo-max-height 10)
  :bind (:map corfu-popupinfo-map
         ("M-n" . corfu-popupinfo-scroll-up)
         ("M-p" . corfu-popupinfo-scroll-down)
         ("M-d" . corfu-popupinfo-documentation)
         ("M-t" . corfu-popupinfo-toggle))
  :config
  (corfu-popupinfo-mode 1))

(use-package nerd-icons-corfu
  :after corfu
  :demand t
  :config
  (add-to-list 'corfu-margin-formatters #'nerd-icons-corfu-formatter))

(use-package completion-preview
  :hook ((prog-mode text-mode) . completion-preview-mode)
  :custom
  (completion-preview-minimum-symbol-length 2))

(use-package cape
  :demand t
  :config
  (add-hook 'completion-at-point-functions #'cape-file)
  (add-hook 'completion-at-point-functions #'cape-dabbrev 90)
  (advice-add 'eglot-completion-at-point :around #'cape-wrap-buster)
  (advice-add 'eglot-completion-at-point :around #'cape-wrap-nonexclusive)
  (advice-add 'comint-completion-at-point :around #'cape-wrap-nonexclusive)
  (advice-add 'pcomplete-completions-at-point :around #'cape-wrap-nonexclusive))

(use-package yasnippet
  :demand t
  :config
  (yas-global-mode 1))

(defun deus-posframe-top-center (info)
  "Place the prompt near the top, centered, as INFO describes.
That is 64 pixels down in a graphical frame and 2 rows down in a terminal."
  (cons (/ (- (plist-get info :parent-frame-width)
              (plist-get info :posframe-width))
           2)
        (if (display-graphic-p) 64 2)))

(defun deus-posframe-size (_buffer)
  "Size the prompt 60% of the frame wide, up to `vertico-count' rows tall."
  (let ((width (round (* (frame-width) 0.6))))
    (list :width width :min-width width
          :min-height 1 :max-height (1+ vertico-count))))

(defun deus-posframe-fringe (frame)
  "Paint the side fringes of the popup FRAME in its own background."
  (when (frame-live-p frame)
    (let ((background (or (frame-parameter frame 'background-color)
                          (face-background 'vertico-posframe nil t))))
      (when (and (stringp background)
                 (not (equal (face-background 'fringe frame) background)))
        (set-face-background 'fringe background frame))))
  frame)

(use-package vertico-posframe
  :after vertico
  :demand t
  :custom
  (vertico-posframe-poshandler #'deus-posframe-top-center)
  (vertico-posframe-size-function #'deus-posframe-size)
  (vertico-posframe-border-width 1)
  (vertico-posframe-parameters `((left-fringe . 12) (right-fringe . 12)
                                 (alpha-background . ,deus-glass)))
  :config
  (face-spec-set 'vertico-posframe
                 `((t :background ,(modus-themes-get-color-value 'bg-dim)))
                 'face-override-spec)
  (face-spec-set 'vertico-posframe-border
                 `((t :background ,(modus-themes-get-color-value 'border)))
                 'face-override-spec)
  (advice-add 'vertico-posframe--show :filter-return #'deus-posframe-fringe)
  (vertico-posframe-mode 1))
