;;; init-project.el --- init-project.el -*- lexical-binding: t; -*-
;;; Commentary:
;;
;;; Code:

(defvar ibuffer-use-other-window)
(defvar project-buffers-viewer)
(defvar project-ignore-buffer-conditions)
(defvar project-switch-commands)
(declare-function ghostel-project "ghostel-project")
(declare-function ghostel-project-new "ghostel-project")
(declare-function magit-project-status "magit-extras")
(declare-function my/project-find-regexp "my-grep-mode")
(declare-function project-name "project")

(with-eval-after-load 'project
  (keymap-set project-prefix-map "g" #'my/project-find-regexp)
  (keymap-set project-prefix-map "m" #'ghostel-project)
  (keymap-set project-prefix-map "M" #'ghostel-project-new)
  (keymap-set project-prefix-map "v" #'magit-project-status)
  (keymap-set project-prefix-map "V" #'project-vc-dir)
  ;; Commands that I want to run on project A while I am at project B.
  (setq
   project-switch-commands
   '((project-switch-to-buffer "Buffer")
     (ghostel-project "Ghostel")
     (ghostel-project-new "New Ghostel")
     (project-find-file "Find file")
     (project-find-dir "Find directory")
     (my/project-find-regexp "Xref")
     (magit-project-status "Magit")
     ;; project-any-command was omitted.
     ;; I haven't figured the use case of it.
     )))

(defun my/project-list-buffers-ibuffer (project &optional files-only)
  "List buffers for PROJECT using Ibuffer.

`ibuffer-use-other-window' is respected.

PROJECT and FILES-ONLY are treated the same as in
`project-list-buffers-ibuffer'."
  (ibuffer
   ibuffer-use-other-window
   (format "*Ibuffer-%s" (project-name project))
   `((predicate . (and
                   (or ,(not files-only) buffer-file-name)
                   (member (current-buffer)
                           (project-buffers ',project)))))))

(setq
 ;; The default implementation of `project-buffers' uses `default-directory' to
 ;; determine whether a buffer belongs to a project.
 ;; Non-file-visiting buffers like Ibuffer inherit `default-directory' from current buffer.
 ;; Use C-u C-x p C-b to list only file-visiting buffers.
 project-buffers-viewer #'my/project-list-buffers-ibuffer)

(setq
 project-ignore-buffer-conditions
 `(
   (and ,(rx string-start "*apheleia-") ,(rx "-log*" string-end))
   (and ,(rx string-start "*EGLOT ") ,(rx " events*" string-end))
   (and ,(rx string-start "*Ibuffer") ,(rx "*" string-end))
   ;; We switch to *Calendar* with `calendar'.
   ,(rx string-start "*Calendar*" string-end)
   ;; We access Magit with `magit-status'.
   ,(rx string-start "magit" (* (not ":")) ": ")
   ;; We switch to the agenda view with C-c a.
   (and ,(rx string-start "*Org Agenda") ,(rx "*" string-end))
   ;; mu4e does not have a custom variable like `gnus-default-directory'.
   ;; So we just hide them.
   ;; `mu4e-compose-mode' has `default-directory' set to `mu4e-attachment-dir'.
   ;; See https://github.com/emacsmirror/mu4e/blob/v1.14.4/mu4e/mu4e-draft.el#L671
   ;; So we do not need to handle it here.
   ,(rx string-start "*mu4e-main*" string-end)
   ,(rx string-start "*mu4e-headers*" string-end)
   ,(rx string-start "*mu4e-article*" string-end)
   ,(rx string-start "*mu4e-last-update*" string-end)))

(provide 'init-project)
;;; init-project.el ends here
