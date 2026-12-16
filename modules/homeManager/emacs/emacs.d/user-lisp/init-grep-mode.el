;;; init-grep-mode.el --- init-grep-mode.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defvar grep-save-buffers)
(defvar grep-quoting-style)
(defvar grep-files-aliases)

;; Do not ask to save buffers before search.
(setq grep-save-buffers nil)
;; Always quote for POSIX shell.
;; This is eventually passed as the optional argument to `shell-quote-argument'.
(setq grep-quoting-style t)

;; `read-regexp' attaches a text property case-fold to the regexp when the user
;; toggles case folding with M-s c.
;; `grep-expand-template' does not respect it.
;; Instead, `grep-expand-template' adds the flag -i only when
;; `case-fold-search' is non-nil and the regexp has no uppercase characters.
;; This advice checks if the text property exists and put -i to MORE-OPTS accordingly.
(defun my/grep-expand-template--around--respect-case-fold (orig template &optional regexp files dir excl more-opts)
  "Make ORIG respect the `case-fold' text property of REGEXP.
TEMPLATE, REGEXP, FILES, DIR, EXCL and MORE-OPTS are passed to ORIG."
  (pcase (and (stringp regexp)
              (> (length regexp) 0)
              (get-text-property 0 'case-fold regexp))
    ('fold
     (let ((case-fold-search nil))
       (funcall orig template regexp files dir excl (cons "-i" more-opts))))
    ('inhibit-fold
     (let ((case-fold-search nil))
       (funcall orig template regexp files dir excl more-opts)))
    (_
     (funcall orig template regexp files dir excl more-opts))))

(advice-add 'grep-expand-template :around #'my/grep-expand-template--around--respect-case-fold)

(defun my/grep-set-grep-files-aliases-with-ripgrep ()
  "Invoke \"rg --type-list\" and set `grep-files-aliases'."
  (setq grep-files-aliases
        (mapcar (lambda (line)
                  ;; Each line of the output looks like "NAME: GLOB, GLOB, ...".
                  ;; It becomes the entry ("NAME" . "GLOB GLOB ...").
                  (unless (string-match "\\`\\([^:]+\\): \\(.+\\)\\'" line)
                    (error "Unexpected line in \"rg --type-list\" output: %S" line))
                  (cons (match-string 1 line)
                        (string-join (split-string (match-string 2 line) ", ") " ")))
                (process-lines "rg" "--type-list"))))

(add-hook 'after-init-hook #'my/grep-set-grep-files-aliases-with-ripgrep)

(provide 'init-grep-mode)
;;; init-grep-mode.el ends here
