;;; init.el -*- lexical-binding: t -*-

(defvar deus-config-directory
  (file-name-directory (or load-file-name user-init-file)))
(load (expand-file-name "paths.el" deus-config-directory) nil t)

(dolist (file '(core ui editing completion dev notes prose writing tools dashboard deusframes keys))
  (load (expand-file-name (format "lisp/%s.el" file) deus-config-directory) nil t))
