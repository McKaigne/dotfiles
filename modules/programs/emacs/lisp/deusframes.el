;;; deusframes.el -*- lexical-binding: t -*-

;; Rounded, frosted-glass SVG backing frames for DeusEmachina popups (vertico,
;; which-key, corfu, corfu-popupinfo, eldoc-box).  A lightweight backing child
;; frame with alpha-background=0 holds a single SVG whose rectangular <mask>
;; punches out the inner child frame's exact rectangle so the inner popup's
;; own `deus-glass' background is never double-blended while its corners
;; and 1px Modus border match the system's radius and gap.

(defvar deus-radius 12)
(defvar deus-gap 8)
(defvar deus-glass 60)
(defvar deusframes-corfu-padding 6
  "Outer pixel padding around `corfu' and `corfu-popupinfo' popups.")

(defconst deusframes--keys '(vertico which-key corfu corfu-popupinfo eldoc)
  "Backing-frame slots pre-created on every graphical parent frame.")

(defun deusframes--alpha ()
  "Return the popup background opacity in [0.0, 1.0] from `deus-glass'."
  (/ (float (or (bound-and-true-p deus-glass) 60)) 100.0))

(defvar deusframes--frames (make-hash-table :test #'equal)
  "Map (KEY . PARENT-FRAME) to the cached backing child frame.")

(defun deusframes--cleanup-parent (parent)
  "Delete all `deusframes' backing frames owned by PARENT."
  (maphash (lambda (k bg)
             (when (eq (cdr k) parent)
               (remhash k deusframes--frames)
               (when (frame-live-p bg)
                 (let ((delete-frame-functions nil))
                   (delete-frame bg)))))
           deusframes--frames))

(add-hook 'delete-frame-functions #'deusframes--cleanup-parent)

(defun deusframes--pixel-coord (val parent-size self-size)
  "Convert frame position VAL to integer pixels within PARENT-SIZE for SELF-SIZE."
  (pcase val
    ((pred integerp) val)
    (`(+ ,n) n)
    (`(- ,n) (- parent-size self-size n))
    (_ (if (numberp val) (round val) 0))))

(defun deusframes--svg (ow oh cut-x cut-y iw ih r bg border alpha)
  "Return an OWxOH rounded SVG with a CUT-X,CUT-Y,IW,IH cutout mask."
  (format
   "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>
  <defs>
    <mask id='cut'>
      <rect x='0' y='0' width='%d' height='%d' fill='white'/>
      <rect x='%d' y='%d' width='%d' height='%d' fill='black'/>
    </mask>
  </defs>
  <rect x='0.5' y='0.5' width='%d' height='%d' rx='%d' ry='%d' fill='%s' fill-opacity='%.2f' mask='url(#cut)'/>
  <rect x='0.5' y='0.5' width='%d' height='%d' rx='%d' ry='%d' fill='none' stroke='%s' stroke-width='1'/>
</svg>"
   ow oh ow oh cut-x cut-y iw ih
   (max 1 (1- ow)) (max 1 (1- oh)) r r bg alpha
   (max 1 (1- ow)) (max 1 (1- oh)) r r border))

(defun deusframes--buffer (key _bg)
  "Return the hidden backing buffer for KEY."
  (let ((buf (get-buffer-create (format " *deusframes:%s*" key))))
    (with-current-buffer buf
      (setq-local cursor-type nil
                  mode-line-format nil
                  header-line-format nil
                  truncate-lines t
                  show-trailing-whitespace nil
                  fringe-indicator-alist nil))
    buf))

(defun deusframes--get-or-create (key parent bg buf)
  "Return a live `deusframes' backing frame for KEY under PARENT."
  (let* ((slot (cons key parent))
         (bg-frame (gethash slot deusframes--frames)))
    (unless (frame-live-p bg-frame)
      (setq bg-frame
            (let ((after-make-frame-functions nil))
              (make-frame
               `((parent-frame . ,parent)
                 (visibility . nil)
                 (left . 0)
                 (top . 0)
                 (width . 1)
                 (height . 1)
                 (undecorated . t)
                 (no-accept-focus . t)
                 (no-focus-on-map . t)
                 (minibuffer . nil)
                 (menu-bar-lines . 0)
                 (tool-bar-lines . 0)
                 (tab-bar-lines . 0)
                 (vertical-scroll-bars . nil)
                 (horizontal-scroll-bars . nil)
                 (left-fringe . 0)
                 (right-fringe . 0)
                 (internal-border-width . 0)
                 (child-frame-border-width . 0)
                 (background-color . ,bg)
                 (alpha-background . 0)
                 (inhibit-double-buffering . nil)
                 (desktop-dont-save . t)
                 (skip-taskbar . t)
                 (unsplittable . t)
                 (deusframes-backing . t)))))
      (set-window-buffer (frame-root-window bg-frame) buf)
      (puthash slot bg-frame deusframes--frames))
    bg-frame))

(defun deusframes--prepare-parent (parent)
  "Pre-create invisible backing frames on graphical top-level frame PARENT.
On Emacs PGTK, sibling child frames paint in creation order, so backing
frames must be created before popup frames such as Corfu or posframe."
  (when (and (frame-live-p parent)
             (display-graphic-p parent)
             (not (frame-parent parent))
             (not (frame-parameter parent 'deusframes-backing)))
    (let ((bg (or (and (fboundp 'modus-themes-get-color-value)
                       (modus-themes-get-color-value 'bg-dim))
                  "#1e1e1e")))
      (dolist (key deusframes--keys)
        (deusframes--get-or-create key parent bg (deusframes--buffer key bg))))))

(add-hook 'after-make-frame-functions #'deusframes--prepare-parent)
(dolist (frame (frame-list))
  (deusframes--prepare-parent frame))

(defun deusframes--show (key inner &optional pad)
  "Display a rounded SVG backing frame behind child frame INNER under KEY."
  (when-let* (((frame-live-p inner))
              ((frame-visible-p inner))
              (parent (frame-parent inner))
              ((frame-live-p parent))
              ((display-graphic-p parent)))
    (let* ((pad (or pad 10))
           (iw (frame-pixel-width inner))
           (ih (frame-pixel-height inner))
           (pw (frame-pixel-width parent))
           (ph (frame-pixel-height parent))
           (ix (deusframes--pixel-coord (frame-parameter inner 'left) pw iw))
           (iy (deusframes--pixel-coord (frame-parameter inner 'top) ph ih))
           (bx (max 0 (- ix pad)))
           (by (max 0 (- iy pad)))
           (cut-x (- ix bx))
           (cut-y (- iy by))
           (ow (+ cut-x iw pad))
           (oh (+ cut-y ih pad))
           (r (max 0 (min deus-radius (/ ow 2) (/ oh 2))))
           (bg (or (and (fboundp 'modus-themes-get-color-value)
                        (modus-themes-get-color-value 'bg-dim))
                   "#1e1e1e"))
           (border (or (and (fboundp 'modus-themes-get-color-value)
                            (modus-themes-get-color-value 'border))
                       "#646464"))
           (alpha (deusframes--alpha))
           (buf (deusframes--buffer key bg))
           (bg-frame (deusframes--get-or-create key parent bg buf))
           (spec (list ow oh cut-x cut-y iw ih r bg border alpha))
           (geo (list bx by ow oh)))
      (unless (equal (frame-parameter bg-frame 'deusframes--spec) spec)
        (with-current-buffer buf
          (let ((inhibit-read-only t))
            (erase-buffer)
            (insert-image (create-image (apply #'deusframes--svg spec) 'svg t))))
        (set-frame-parameter bg-frame 'deusframes--spec spec))
      (unless (equal (frame-parameter bg-frame 'deusframes--geo) geo)
        (modify-frame-parameters
         bg-frame
         `((left . ,bx)
           (top . ,by)
           (width . (text-pixels . ,ow))
           (height . (text-pixels . ,oh))
           (background-color . ,bg)))
        (set-frame-parameter bg-frame 'deusframes--geo geo))
      (unless (eq (frame-parameter inner 'z-group) 'above)
        (set-frame-parameter inner 'z-group 'above))
      (unless (frame-visible-p bg-frame)
        (make-frame-visible bg-frame))
      (raise-frame inner)
      bg-frame)))

(defun deusframes--hide (key)
  "Hide every `deusframes' backing frame associated with KEY."
  (maphash (lambda (k bg)
             (when (and (eq (car k) key) (frame-live-p bg) (frame-visible-p bg))
               (make-frame-invisible bg)))
           deusframes--frames))

(with-eval-after-load 'vertico-posframe
  (defun deusframes--vertico-show (frame)
    (deusframes--show 'vertico frame 10)
    frame)
  (defun deusframes--vertico-exit (&rest _)
    (when (<= (minibuffer-depth) 1)
      (deusframes--hide 'vertico)))
  (defun deusframes--vertico-cleanup (&rest _)
    (deusframes--hide 'vertico))
  (defun deusframes--vertico-multiform (&rest _)
    (when-let* ((buf (get-buffer vertico-posframe--buffer))
                (frame (buffer-local-value 'posframe--frame buf)))
      (unless (and (frame-live-p frame) (frame-visible-p frame))
        (deusframes--hide 'vertico))))
  (advice-add 'vertico-posframe--show :filter-return #'deusframes--vertico-show)
  (advice-add 'vertico-posframe--minibuffer-exit-hook :after #'deusframes--vertico-exit)
  (advice-add 'vertico-posframe-cleanup :after #'deusframes--vertico-cleanup)
  (advice-add 'vertico-posframe--multiform-function :after #'deusframes--vertico-multiform))

(with-eval-after-load 'which-key-posframe
  (defun deusframes--which-key-show (frame)
    (deusframes--show 'which-key frame 10)
    frame)
  (defun deusframes--which-key-hide (&rest _)
    (deusframes--hide 'which-key))
  (advice-add 'which-key-posframe--show-buffer :filter-return #'deusframes--which-key-show)
  (advice-add 'which-key-posframe--hide :after #'deusframes--which-key-hide))

(with-eval-after-load 'corfu
  (defun deusframes--corfu-show (&rest _)
    (when (bound-and-true-p corfu--frame)
      (deusframes--show 'corfu corfu--frame deusframes-corfu-padding)))
  (defun deusframes--corfu-hide (&rest _)
    (deusframes--hide 'corfu)
    (deusframes--hide 'corfu-popupinfo))
  (advice-add 'corfu--popup-show :after #'deusframes--corfu-show)
  (advice-add 'corfu--popup-hide :after #'deusframes--corfu-hide))

(with-eval-after-load 'corfu-popupinfo
  (defun deusframes--corfu-popupinfo-area (area)
    "Offset `corfu-popupinfo' AREA so rounded cards keep `deus-gap' apart."
    (pcase-let ((`(,x ,y ,w ,h ,dir) area))
      (if-let* (((frame-live-p (bound-and-true-p corfu--frame)))
                (parent (frame-parent corfu--frame))
                ((and (frame-live-p parent) (display-graphic-p parent))))
          (let* ((pad deusframes-corfu-padding)
                 (shift (+ (* 2 pad) deus-gap))
                 (pw (frame-pixel-width parent))
                 (ph (frame-pixel-height parent))
                 (cy (or (frame-parameter corfu--frame 'top) 0)))
            (pcase dir
              ('right
               (setq x (+ x shift)
                     w (max (frame-char-width parent) (min w (- pw pad x)))))
              ('left
               (let ((nx (max pad (- x shift))))
                 (setq w (max (frame-char-width parent) (- w (max 0 (- shift (- x nx)))))
                       x nx)))
              ('vertical
               (if (and (integerp cy) (< y cy))
                   (let ((ny (max pad (- y shift))))
                     (setq h (max (frame-char-height parent) (- h (max 0 (- shift (- y ny)))))
                           y ny))
                 (setq y (+ y shift)
                       h (max (frame-char-height parent) (min h (- ph pad y))))))))
        nil)
      (list x y w h dir)))
  (defun deusframes--corfu-popupinfo-show (&rest _)
    (if (and (bound-and-true-p corfu-popupinfo--frame)
             (frame-live-p corfu-popupinfo--frame)
             (frame-visible-p corfu-popupinfo--frame))
        (deusframes--show 'corfu-popupinfo corfu-popupinfo--frame deusframes-corfu-padding)
      (deusframes--hide 'corfu-popupinfo)))
  (defun deusframes--corfu-popupinfo-hide (&rest _)
    (deusframes--hide 'corfu-popupinfo))
  (advice-add 'corfu-popupinfo--area :filter-return #'deusframes--corfu-popupinfo-area)
  (advice-add 'corfu-popupinfo--show :after #'deusframes--corfu-popupinfo-show)
  (advice-add 'corfu-popupinfo--hide :after #'deusframes--corfu-popupinfo-hide))

(with-eval-after-load 'eldoc-box
  (defun deusframes--eldoc-show (&rest _)
    (when (bound-and-true-p eldoc-box--frame)
      (deusframes--show 'eldoc eldoc-box--frame 10)))
  (defun deusframes--eldoc-hide (&rest _)
    (deusframes--hide 'eldoc))
  (advice-add 'eldoc-box--display :after #'deusframes--eldoc-show)
  (advice-add 'eldoc-box-quit-frame :after #'deusframes--eldoc-hide))
