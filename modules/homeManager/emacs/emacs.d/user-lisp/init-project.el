;;; init-project.el --- init-project.el -*- lexical-binding: t; -*-
;;; Commentary:
;;
;;; Code:

(defvar ibuffer-use-other-window)
(defvar project-buffers-viewer)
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
   '((ghostel-project "Ghostel")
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

(provide 'init-project)
;;; init-project.el ends here
