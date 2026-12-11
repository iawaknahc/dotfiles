;;; init-tempel.el --- init-tempel.el -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(require 'calendar)

(defvar tempel-map)
(defvar tempel-template-sources)
(declare-function tempel-next "tempel")
(declare-function tempel-previous "tempel")

(defun my/tempel-templates-elisp ()
  "Return a list of Elisp Tempel templates."
  (let* ((file-name (buffer-file-name))
         (file (if file-name (file-name-base file-name) "NO_FILE")))
    `((elispfeature
       ";;; " ,file ".el --- " ,file ".el -*- lexical-binding: t -*-" n
       ";;; Commentary:" n
       ";;; Code:" n
       n
       q
       n
       n
       "(provide '" ,file ")" n
       ";;; " ,file ".el ends here" n
       :ann "Elisp file header"
       :doc "Elisp file header"))))

(setq
 tempel-template-sources
 nil)

(defun my/tempel--add-my/tempel-templates-elisp-to-tempel-template-sources ()
  "Add `my/tempel-templates-elisp' to `tempel-template-sources'."
  (add-hook 'tempel-template-sources 'my/tempel-templates-elisp nil t))
(add-hook 'emacs-lisp-mode-hook #'my/tempel--add-my/tempel-templates-elisp-to-tempel-template-sources)

;; We have configured the integration between tempel and `completion-at-point-functions'.
;; tempel has configured `exit-function' so we do not need to bind `tempel-complete' or `tempel-expand'.
(with-eval-after-load 'tempel
  (keymap-set tempel-map "TAB" #'tempel-next)
  (keymap-set tempel-map "<backtab>" #'tempel-previous)
  (keymap-set tempel-map "S-TAB" #'tempel-previous))

(provide 'init-tempel)
;;; init-tempel.el ends here
