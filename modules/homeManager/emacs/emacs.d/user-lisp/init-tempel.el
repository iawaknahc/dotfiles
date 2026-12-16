;;; init-tempel.el --- init-tempel.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'calendar)

(defvar tempel-map)
(defvar tempel-template-sources)
(declare-function tempel-next "tempel")
(declare-function tempel-previous "tempel")

(defconst
  my/tempel-templates-source--elisp
  '((elispfeature
     (p (let* ((file-name (buffer-file-name))
               (file (if file-name (file-name-base file-name) "NO_FILE")))
          file)
        file
        :noinsert)
     ";;; " (s file) ".el --- " (s file) ".el -*- lexical-binding: t; -*-" n
     ";;; Commentary:" n
     ";;; Code:" n
     n
     q
     n
     n
     "(provide '" (s file) ")" n
     ";;; " (s file) ".el ends here" n
     :ann "Elisp file header"
     :doc "Elisp file header"))
  "Templates for Elisp.")

(defconst
  my/tempel-templates-source--comment
  '((/**
     "/**" n
     "*" n
     "*/" >
     :post (progn
             (forward-line -1)
             (indent-according-to-mode)
             (end-of-line)
             (insert " "))
     :ann "C-style doc comment"
     :doc "C-style doc comment"))
  "Templates for inserting comments.")

(setq tempel-template-sources '(my/tempel-templates-source--elisp
                                my/tempel-templates-source--comment))

;; We have configured the integration between tempel and `completion-at-point-functions'.
;; tempel has configured `exit-function' so we do not need to bind `tempel-complete' or `tempel-expand'.
(with-eval-after-load 'tempel
  (keymap-set tempel-map "TAB" #'tempel-next)
  (keymap-set tempel-map "<backtab>" #'tempel-previous)
  (keymap-set tempel-map "S-TAB" #'tempel-previous))

(provide 'init-tempel)
;;; init-tempel.el ends here
