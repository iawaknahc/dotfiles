;;; init-show-paren.el --- init-show-paren.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(setq show-paren-context-when-offscreen t)
(setq show-paren-highlight-openparen t)
;; Highlight parenthesis only for non-Lisp languages.
(setq show-paren-style 'parenthesis)
(setq show-paren-when-point-in-periphery t)
(setq show-paren-when-point-inside-paren t)

(with-eval-after-load 'paren
  (setopt show-paren-delay 0))

(defun my/show-paren--set-show-paren-style-to-expression ()
  "Set `show-paren-style' to expression buffer-locally."
  (setq-local show-paren-style 'expression))

;; But for Lisp languages, highlight the whole expression because there are too many parenthesis.
(add-hook 'lisp-data-mode-hook #'my/show-paren--set-show-paren-style-to-expression)

(provide 'init-show-paren)
;;; init-show-paren.el ends here
