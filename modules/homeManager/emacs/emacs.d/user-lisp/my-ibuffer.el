;;; my-ibuffer.el --- my-ibuffer.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'ibuf-ext)
(require 'project)

(defun my/ibuffer-project-list-projects ()
  "Return known projects and projects of live buffers.

Known projects are sourced from `project-known-project-roots'.
Live buffers are sourced from `buffer-list'."
  (let* ((known-project-roots (project-known-project-roots))
         (known-projects (seq-map (lambda (project-root)
                                    (project-current nil project-root))
                                  known-project-roots))
         (live-projects (seq-map (lambda (buf)
                                   (with-current-buffer buf (project-current)))
                                 (buffer-list))))
    (seq-uniq (delq nil (append known-projects live-projects)))))

(define-ibuffer-filter project
    "Filter by project."
  (:description
   "project"
   :reader
   (project-read-project))
  (with-current-buffer buf
    (when-let* ((project (project-current)))
      (equal project qualifier))))

;;;###autoload
(defun my/ibuffer-project-generate-filter-groups ()
  "Generate a list of filter groups for projects."
  (let* ((projects (my/ibuffer-project-list-projects))
         (filters (seq-map (lambda (project)
                             `(,(prin1-to-string project) (project . ,project)))
                           projects)))
    filters))

(provide 'my-ibuffer)
;;; my-ibuffer.el ends here
