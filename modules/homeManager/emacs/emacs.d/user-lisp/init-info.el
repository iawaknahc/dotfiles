;;; init-info.el --- init-info.el -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(defvar Info-directory-list)

(defun my/info-apropos (s)
  "Like `info-apropos', but defaults to S at point."
  (interactive
   (let ((sym (thing-at-point 'symbol t)))
     (list (read-string (format-prompt "Info apropos" sym) nil nil sym))))
  (info-apropos s))

(keymap-global-set "C-c i" #'my/info-apropos)

;; Make all Info manuals installed in the Nix profile available in Emacs.
(with-eval-after-load 'info
  (add-to-list 'Info-directory-list "~/.nix-profile/share/info"))

(provide 'init-info)
;;; init-info.el ends here
