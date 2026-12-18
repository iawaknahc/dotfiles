;;; init-ibuffer.el --- init-ibuffer.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'ibuf-ext)
(declare-function my/ibuffer-project-generate-filter-groups "my-ibuffer")

(setq
 ibuffer-saved-filter-groups
 `(("Main"
    ("Ghostel" (mode . ghostel-mode))
    ("Process" (process))
    ("Dired" (mode . dired-mode))
    ("Read-only file" (and
                       (visiting-file)
                       (predicate . buffer-read-only)))
    ("Magit" (name . ,(rx string-start "magit" (* (not ":")) ": ")))
    ("mu4e" (or
             (name . ,(rx string-start "*mu4e-main*" string-end))
             (name . ,(rx string-start "*mu4e-headers*" string-end))
             (name . ,(rx string-start "*mu4e-article*" string-end))
             (name . ,(rx string-start "*mu4e-last-update*" string-end))))
    ("Org" (mode . org-mode))
    ("Star" (name . ,(rx string-start "*"))))))

(defun my/ibuffer-activate-default-setup ()
  "Activate the default setup."
  (setq-local
   ibuffer-filter-groups
   (append
    (cdr (assoc "Main" ibuffer-saved-filter-groups))
    (my/ibuffer-project-generate-filter-groups)
    nil))
  (setq-local ibuffer-hidden-filter-groups '("Magit" "mu4e" "Org" "Star")))

(add-hook 'ibuffer-mode-hook #'my/ibuffer-activate-default-setup)

(provide 'init-ibuffer)
;;; init-ibuffer.el ends here
