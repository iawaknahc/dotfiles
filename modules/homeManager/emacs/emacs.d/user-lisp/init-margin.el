;;; init-margin.el --- init-margin.el -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(setq-default
 ;; 1 column for `diff-hl-margin-mode'.
 ;; 1 column for `eglot-code-action-indications'.
 ;;
 ;; Up to 1 column for `flymake-indicator-type' and `flymake-margin-indicators-string'.
 ;; Note that as of Emacs 31, Flymake draws one indicator per diagnostic on each line.
 ;; So a line with many diagnostics can overflow.
 ;;
 ;; 1 column for `hs-show-indicators' and `hs-indicator-type'.
 ;; hideshow automatically adjusts `left-margin-width' itself.
 ;; See https://github.com/emacs-mirror/emacs/blob/emacs-31.1/lisp/progmodes/hideshow.el#L1600
 ;; So no need to reserve space for hideshow.
 ;;
 ;; 1 column for `outline-minor-mode-use-buttons'.
 ;; outline automatically adjusts `left-margin-width' itself.
 ;; See https://github.com/emacs-mirror/emacs/blob/emacs-31.1/lisp/outline.el#L588-L589
 ;; So no need to reserve space for outline.
 left-margin-width 3)

(provide 'init-margin)
;;; init-margin.el ends here
