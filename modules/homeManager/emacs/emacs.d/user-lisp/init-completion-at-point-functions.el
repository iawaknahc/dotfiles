;;; init-completion-at-point-functions.el --- init-completion-at-point-functions.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'cl-lib)

(defvar cape-file-directory)
(defvar cape-file-prefix)
(declare-function cape-capf-properties "cape")
(declare-function cape-capf-super "cape")
(declare-function cape-dabbrev "cape")
(declare-function cape-file "cape")
(declare-function cape-wrap-nonexclusive "cape")
(declare-function cape-wrap-prefix-length "cape")
(declare-function cape-wrap-properties "cape")
(declare-function cape-wrap-sort "cape")
(declare-function cape-wrap-trigger "cape")
(declare-function eglot-completion-at-point "eglot")
(declare-function pcomplete-completions-at-point "pcomplete")
(declare-function tempel-complete "tempel")

;;;; Options
(setq cape-file-directory #'my/resolve-directory-before-point)
(setq cape-file-prefix '("/" "~/" "./" "../"))
;; Forbid `text-mode' to add `ispell-completion-at-point' to `completion-at-point-functions'.
(setq text-mode-ispell-word-completion nil)

;;;; `cape-file'
(defun my/get-filepath-before-point ()
  "Looking before point and see if there is a filepath.
Return the filepath if found, otherwise nil."
  (let (result
        (end (point))
        (bol (pos-bol))
        (regexp (rx (or (seq
                         (in "`\"'")
                         (group-n 1
                           (| "/" "~/" "./" "../")
                           (* (in "- !#$%&()*+,./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_abcdefghijklmnopqrstuvwxyz{|}~"))))
                        (seq
                         (| line-start space)
                         (group-n 1
                           (| "/" "~/" "./" "../")
                           (* (in  "-!#$%&()*+,./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_abcdefghijklmnopqrstuvwxyz{|}~"))))))))
    (save-excursion
      (goto-char bol)
      (while (re-search-forward regexp end t)
        (when (= (match-end 0) end)
          (setq result (buffer-substring-no-properties (match-beginning 1) (match-end 1)))))
      result)))

(defun my/expand-filepath-before-point ()
  "Expand the filepath before point to an absolute path.
The filepath may or may not exist.

Return nil if the string before point is not a filepath."
  (when-let* ((non-essential t)
              (filepath (my/get-filepath-before-point))
              (base-directory (or (and buffer-file-name (file-name-directory buffer-file-name))
                                  default-directory)))
    (expand-file-name filepath base-directory)))

(defun my/resolve-directory-before-point ()
  "Return the existing directory containing the filepath before point.

The returned path ends in a slash.
Return /homeless-shelter if there is no such directory."
  (let* ((non-essential t)
         (filepath (my/expand-filepath-before-point))
         (directory (and filepath (file-name-directory filepath))))
    (if (and directory (file-directory-p directory))
        directory
      "/homeless-shelter")))

;;;; `tempel-complete'
(defun my/tempel-capf ()
  "`tempel-complete' triggered by @."
  (cape-wrap-trigger #'tempel-complete ?@))

;;;; `pcomplete-completions-at-point'
(defun my/pcomplete-completions-at-point--around (capf)
  "Advise CAPF to improve user experience.

If it is `org-mode', then add :company-prefix-length t.
This triggers auto completion when the string before point is #+.

Always add :annotation-function to show this candidate is from pcomplete."
  (let* ((arguments (list capf :annotation-function (cl-constantly " Pcomplete"))))
    (when (derived-mode-p 'org-mode)
      (setq arguments (append arguments (list :company-prefix-length t))))
    (apply #'cape-wrap-properties arguments)))

(advice-add #'pcomplete-completions-at-point :around #'my/pcomplete-completions-at-point--around)

;;;; `ispell-completion-at-point'
(defun my/ispell-completion-at-point--around (capf)
  "Advise CAPF to add annotation and require a prefix of at least 1 character."
  (cape-wrap-prefix-length
   (cape-capf-properties capf :annotation-function (cl-constantly " Ispell"))
   1))

(advice-add #'ispell-completion-at-point :around #'my/ispell-completion-at-point--around)

;;;; `eglot-completion-at-point'
(advice-add #'eglot-completion-at-point :around #'cape-wrap-nonexclusive)

;;;; Dabbrev and Ispell.
(defun my/dabbrev-ispell-capf ()
  "Merge `cape-dabbrev' and `ispell-completion-at-point'.
`cape-capf-super' forces :display-sort-function `identity'.
`cape-wrap-sort' drops it so Corfu falls back to `corfu-sort-function',
i.e. prescient, which learns from the words I pick."
  (cape-wrap-sort (cape-capf-super #'cape-dabbrev #'ispell-completion-at-point)))

;;;; Hooks
(defun my/cape-add-capfs ()
  "Add CAPFs to `completion-at-point-functions'.

We order the CAPFs in a co-operative way.
For CAPFs that require a prefix to trigger, they have a depth less than 0.

CAPF of depth 0 is assumed to be injected by the major mode.
They are usually `elisp-completion-at-point' or `eglot-completion-at-point'.
They are assumed to behave well and return candidates for local variables.
They are also assumed to be :exclusive no.

`my/dabbrev-ispell-capf' has a depth of 1 acting as a fallback only."
  (add-hook 'completion-at-point-functions #'my/tempel-capf         -2 t)
  (add-hook 'completion-at-point-functions #'cape-file              -1 t)
  (add-hook 'completion-at-point-functions #'my/dabbrev-ispell-capf  1 t))

(add-hook 'conf-mode-hook #'my/cape-add-capfs)
(add-hook 'prog-mode-hook #'my/cape-add-capfs)
(add-hook 'text-mode-hook #'my/cape-add-capfs)

(provide 'init-completion-at-point-functions)
;;; init-completion-at-point-functions.el ends here
