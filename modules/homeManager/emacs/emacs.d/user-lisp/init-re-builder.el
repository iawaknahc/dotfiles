;;; init-re-builder.el --- init-re-builder.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defvar reb-lisp-mode-map)
(defvar reb-mode-map)
(defvar reb-re-syntax)
(declare-function reb-target-value "re-builder")
(declare-function reb-update-regexp "re-builder")

;; Start re-builder in string syntax.
(setq-default reb-re-syntax 'string)

(defun my/reb-copy ()
  "Copy the current regexp according to `reb-re-syntax'.

When `reb-re-syntax' is read, a Lisp string literal is copied,
readable by `read'.
When `reb-re-syntax' is string, the regexp as typed at prompt,
e.g. `project-find-regexp' is copiped.
When `reb-re-syntax' is rx, the rx form is copied,
ready to put inside (rx ...).

`reb-copy' always copies the regexp as a Lisp string literal
regardless of `reb-re-syntax'."
  (interactive)
  (reb-update-regexp)
  (let ((text (pcase reb-re-syntax
                ('read (prin1-to-string (reb-target-value 'reb-regexp)))
                ('string (reb-target-value 'reb-regexp))
                ('rx (prin1-to-string
                      ;; Same evaluation as `reb-cook-regexp'.
                      (eval (car (read-from-string (reb-target-value 'reb-regexp-src))))))
                (_ (error "Unexpected `reb-re-syntax': %S" reb-re-syntax)))))
    (kill-new text)
    (message "Copied `%s' to kill-ring" text)))

(with-eval-after-load 're-builder
  ;; C-c C-w is bound to `reb-copy'.
  ;; So we bind `my/reb-copy' to C-c w.
  (keymap-set reb-mode-map "C-c w" #'my/reb-copy)
  (keymap-set reb-lisp-mode-map "C-c w" #'my/reb-copy))

(provide 'init-re-builder)
;;; init-re-builder.el ends here
