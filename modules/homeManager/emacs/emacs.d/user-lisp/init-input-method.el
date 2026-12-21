;;; init-input-method.el --- init-input-method.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(declare-function evil-normal-state-p "evil-states")

(defun my/input-method-switch-to-english ()
  "Switch input method to English."
  (make-process
   :name "macism"
   :command (list "macism" "com.apple.keylayout.ABC")
   :buffer nil
   :noquery t)
  nil)

;; Switch back to English when we are no longer typing.
(add-hook 'evil-insert-state-exit-hook #'my/input-method-switch-to-english)
(add-hook 'evil-replace-state-exit-hook #'my/input-method-switch-to-english)
(add-hook 'evil-emacs-state-exit-hook #'my/input-method-switch-to-english)
(add-hook 'isearch-mode-end-hook #'my/input-method-switch-to-english)
(add-hook 'minibuffer-exit-hook #'my/input-method-switch-to-english)

;; Switch back to English when minibuffer is opened.
;; Most of the time, I type English in the minibuffer.
(add-hook 'minibuffer-setup-hook #'my/input-method-switch-to-english)

(provide 'init-input-method)
;;; init-input-method.el ends here
