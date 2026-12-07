;;; _nixmacs-splash.el --- Build the Nixmacs splash animation -*- lexical-binding: t -*-

;; Run at build time:
;;   emacs --batch -l _nixmacs-splash.el ART.lua DARK-HEX LIGHT-HEX OUT.eld
;; ART.lua is a splash from the milli-splashes gallery, published as plain
;; Lua frame data. Its frames are grey: each grey level is mapped onto the
;; range from DARK to LIGHT. OUT.eld holds one list per frame,
;; (DELAY-MS ROW...), each ROW a list of (TEXT . COLOUR) runs.

(require 'subr-x)

(defun nixmacs-art-rgb (hex)
  "Return HEX (#rrggbb) as a list of three numbers from 0 to 1."
  (mapcar (lambda (start) (/ (string-to-number (substring hex start (+ start 2)) 16) 255.0))
          '(1 3 5)))

(let* ((source (pop command-line-args-left))
       (dark (nixmacs-art-rgb (pop command-line-args-left)))
       (light (nixmacs-art-rgb (pop command-line-args-left)))
       (target (pop command-line-args-left))
       (lua (with-temp-buffer
              (set-buffer-multibyte t)
              (let ((coding-system-for-read 'utf-8))
                (insert-file-contents source))
              (buffer-string)))
       (block (lambda (kind n)
                (unless (string-match
                         (format "M\\.%s\\[%d\\] = (function() return {\\(\\(?:.\\|\n\\)*?\\)\n} end)()"
                                 kind n)
                         lua)
                  (error "No %s %d" kind n))
                (match-string 1 lua)))
       (matches (lambda (regexp text)
                  (let ((start 0) found)
                    (while (string-match regexp text start)
                      (push (match-string 0 text) found)
                      (setq start (match-end 0)))
                    (nreverse found))))
       (shade (lambda (hex)
                (let* ((grey (/ (apply #'+ (nixmacs-art-rgb hex)) 3.0))
                       (level (/ (round (* grey 8)) 8.0)))
                  (apply #'format "#%02x%02x%02x"
                         (seq-mapn (lambda (from to) (round (* 255 (+ from (* level (- to from))))))
                                   dark light)))))
       (delays (progn
                 (string-match "delays = {\\([^}]*\\)}" lua)
                 (mapcar #'string-to-number
                         (split-string (match-string 1 lua) "," t "[ \n]+"))))
       (frames
        (seq-map-indexed
         (lambda (delay index)
           (let* ((n (1+ index))
                  (rows (mapcar (lambda (quoted) (substring quoted 1 -1))
                                (funcall matches "\"[^\"]*\"" (funcall block "frames" n))))
                  (spans (seq-keep
                          (lambda (line)
                            (when (string-prefix-p "{" (string-trim line))
                              (mapcar (lambda (span)
                                        (string-match "{\\([0-9]+\\),\\([0-9]+\\),\"\\(#[[:xdigit:]]\\{6\\}\\)\"" span)
                                        (list (string-to-number (match-string 1 span))
                                              (string-to-number (match-string 2 span))
                                              (match-string 3 span)))
                                      (funcall matches "{[0-9]+,[0-9]+,\"#[[:xdigit:]]\\{6\\}\",\"[^\"]*\"}" line))))
                          (split-string (funcall block "colors" n) "\n" t))))
             (unless (= (length rows) (length spans))
               (error "Frame %d has %d rows but %d colour rows" n (length rows) (length spans)))
             (cons delay
                   (seq-mapn
                    (lambda (row row-spans)
                      (let ((bytes (encode-coding-string row 'utf-8)) runs)
                        (dolist (span row-spans)
                          (let ((text (decode-coding-string
                                       (substring bytes (nth 0 span) (nth 1 span)) 'utf-8))
                                (colour (funcall shade (nth 2 span))))
                            (if (equal (cdar runs) colour)
                                (setcar (car runs) (concat (caar runs) text))
                              (push (cons text colour) runs))))
                        (setq runs (nreverse runs))
                        (unless (equal (mapconcat #'car runs) row)
                          (error "Frame %d's colours don't cover its rows" n))
                        runs))
                    rows spans))))
         delays)))
  (with-temp-file target
    (set-buffer-file-coding-system 'utf-8)
    (insert ";;; Nixmacs splash, generated -*- lexical-binding: t -*-\n")
    (let ((print-escape-multibyte nil) (print-length nil) (print-level nil))
      (prin1 frames (current-buffer)))
    (insert "\n")))
