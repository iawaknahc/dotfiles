;;; init-indent-tabs-mode.el --- init-indent-tabs-mode.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

;; Turn off indent-tabs-mode.
;; Languages that use tabs, like Go, their major modes will turn it on.
(setq-default indent-tabs-mode nil)
;; `indent-tabs-mode' has no lighter.
;; We add one for it.
(add-to-list 'minor-mode-alist `(indent-tabs-mode ,(propertize " Tabs" 'face 'warning)))

(provide 'init-indent-tabs-mode)
;;; init-indent-tabs-mode.el ends here
