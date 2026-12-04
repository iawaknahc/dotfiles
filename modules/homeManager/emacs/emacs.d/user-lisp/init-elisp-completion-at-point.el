;;; init-elisp-completion-at-point.el --- init-elisp-completion-at-point.el -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(require 'marginalia)

(defun my/elisp-completion-at-point-annotation-function (candidate)
  "Annotation function for `elisp-completion-at-point'.
CANDIDATE is used as usual."
  (when-let* ((sym (intern-soft candidate))
              (class (marginalia--symbol-class sym))
              (help-echo (get-text-property 0 'help-echo class))
              (annotation (if (string-empty-p help-echo) "x lexical" help-echo)))
    (marginalia--fields
     (annotation :face 'marginalia-type))))

(defun my/elisp-completion-at-point--around (capf)
  "Improve CAPF.

CAPF is `elisp-completion-at-point'.

The improvements are:

1. Add category `symbol' because `elisp-completion-at-point' does not do it.
2. Add annotation function because `elisp-completion-at-point' does not do it.
3. Add exclusive no to make `elisp-completion-at-point' more cooperative."
  (pcase (funcall capf)
    (`(,beg ,end ,table . ,plist)
     ;; Add both properties to the table metadata and to the plist,
     ;; because consumers read different places:
     ;; - `consult-completion-in-region' drops :category from the plist,
     ;;   so the category must be in the table metadata.
     ;; - `cape-wrap-super' drops table metadata and forwards
     ;;   :annotation-function from the plist, so the annotation function
     ;;   must be in the plist.
     `(,beg
       ,end
       ;; The tables of `elisp-completion-at-point' have no metadata, so
       ;; replacing it with `completion-table-with-metadata' loses nothing.
       ,(completion-table-with-metadata
         table
         '((category . symbol)
           (annotation-function . my/elisp-completion-at-point-annotation-function)))
       ;; PLIST may contain its own :annotation-function.
       ;; Place ours before the splice so `plist-get' finds ours first.
       :category symbol
       :annotation-function my/elisp-completion-at-point-annotation-function
       ;; This cannot be added to the metadata of the table.
       ;; It will only be read from here.
       :exclusive no
       ,@plist))))

(advice-add 'elisp-completion-at-point :around #'my/elisp-completion-at-point--around)

(provide 'init-elisp-completion-at-point)
;;; init-elisp-completion-at-point.el ends here
