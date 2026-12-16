;;; init-editorconfig-mode.el --- init-editorconfig-mode.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defvar editorconfig-trim-whitespaces-mode)

(add-hook 'after-init-hook #'editorconfig-mode)

;; By default, `delete-trailing-whitespace' is used to trim trailing whitespaces.
;; It does not understand syntax, and it could delete meaningful
;; trailing whitespaces in multiline string literal.
;; We turn off the support for trim_trailing_whitespace.
(define-minor-mode my/editorconfig-trim-whitespaces-mode
  "Ignore EditorConfig's trim_trailing_whitespace.")
(setq editorconfig-trim-whitespaces-mode #'my/editorconfig-trim-whitespaces-mode)

(provide 'init-editorconfig-mode)
;;; init-editorconfig-mode.el ends here
