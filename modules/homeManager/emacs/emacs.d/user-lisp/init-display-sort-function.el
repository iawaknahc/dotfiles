;;; init-display-sort-function.el --- init-display-sort-function.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defvar corfu-prescient-enable-filtering)
(defvar prescient-aggressive-file-save)
(defvar vertico-prescient-enable-filtering)
(declare-function corfu-prescient-mode "corfu-prescient")
(declare-function prescient-persist-mode "prescient")
(declare-function vertico-prescient-mode "vertico-prescient")

(setq prescient-aggressive-file-save t)
(add-hook
 'after-init-hook
 (lambda ()
   (require 'prescient) ; because prescient-persist-mode is not autoloaded.
   (prescient-persist-mode 1)))

;; We do not use prescient for its completion style.
(setq corfu-prescient-enable-filtering nil)
(setq vertico-prescient-enable-filtering nil)

;; Turn on prescient for its sorting (recency, then frequency, then length).
;; Note that prescient is only used when the completion table
;; does not specify its display-sort-function.
(add-hook 'after-init-hook #'corfu-prescient-mode)
(add-hook 'after-init-hook #'vertico-prescient-mode)

(provide 'init-display-sort-function)
;;; init-display-sort-function.el ends here
