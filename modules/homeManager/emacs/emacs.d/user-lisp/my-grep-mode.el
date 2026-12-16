;;; my-grep-mode.el --- my-grep-mode.el -*- lexical-binding: t; -*-
;;; Commentary:
;;
;; To search in a project, just use `my/project-find-regexp' (C-x p g).
;; Unlike `project-find-regexp', it does not accept prefix argument.
;; Instead, it always prompts for the regexp to search, the base directory, and
;; a list of filename patterns.
;; The base directory is the project root by default.
;; The list of filename patterns can just be empty.
;; A filename pattern is either an entry in `grep-files-aliases',
;; or a space-separated string which will be split by `split-string' before passing
;; to `wildcard-to-regexp'.
;; Note that the result is shown in a XREF buffer, not a `grep-mode' buffer.
;;
;; By default, the search is done in a smart case way.
;; If the search term has an uppercase character,
;; then it is case-sensitive.
;; To force case-sensitive search, press M-s c once.
;; To force case-insensitive search, press M-s c twice.
;; This works because `read-regexp' is used behind the scenes.
;;
;; Compared to `project-find-regexp', `my/project-find-regexp' offers:
;; 1. Refining the search with `repeat-complex-command' (C-x M-:).
;;    It is because `my/project-find-regexp' records the three prompts in three arguments.
;; 2. A unified interface, no more different behavior based on prefix argument.
;; 3. An integration with `multi-file-replace-regexp-as-diff', via
;;    `my/project-find-regexp-replace', which see.
;;
;; To do search-and-replace, do the search with `my/project-find-regexp' first.
;; In the *xref* buffer, M-x `my/project-find-regexp-replace'.
;; It will prompt for a replacement.
;; The replacement is an ordinary Emacs regexp replacement,
;; so back references like \1 are allowed.
;; The command uses `multi-file-replace-regexp-as-diff' behind the scenes,
;; so a diff buffer is produced.
;; If the changes are good, M-x `diff-apply-buffer' to apply the diff.
;; If all hunks apply cleanly, the changed buffers will be saved automatically.
;;
;;; Code:

(require 'grep)
(require 'project)
(require 'my-xref)

(defvar-local my/project-find-regexp-regexp nil
  "The regexp used in `my/project-find-regexp'.")

(defun my/project--all-directories (root files)
  "Return the directories of FILES and their parents up to ROOT.

All paths returned are expanded."
  (let* ((root (file-name-as-directory (expand-file-name root)))
         (seen (make-hash-table :test #'equal))
         (dirs nil))
    (dolist (file files)
      (let* ((directory (file-name-directory (expand-file-name file))))
        (while (and directory (string-prefix-p root directory) (not (gethash directory seen)))
          (puthash directory t seen)
          (push directory dirs)
          (setq directory (file-name-directory (directory-file-name directory))))))
    (nreverse dirs)))

(defun my/project-find-regexp--case-fold-search (regexp)
  "Return the value of `case-fold-search' to use for REGEXP.
If REGEXP has the text property `case-fold', which `read-regexp' attaches,
the value of the text property determines the value of `case-fold-search'.
Otherwise, if `case-fold-search' is non-nil,
an uppercase character in REGEXP makes the search case-sensitive."
  (if (get-text-property 0 'case-fold regexp)
      (read-regexp-case-fold-search regexp)
    (and case-fold-search (isearch-no-upper-case-p regexp t))))

;;;###autoload
(defun my/project-find-regexp (regexp &optional directory filename-patterns)
  "An improved version of `project-find-regexp'.

Always prompt for REGEXP, DIRECTORY, and FILENAME-PATTERNS.
When called non-interactively, DIRECTORY is the project root by default,
and FILENAME-PATTERNS is an empty list, which matches all files.

Return nil."
  (interactive
   (let* ((proj (project-current t))
          (regexp (project--read-regexp)))
     (when (string-empty-p regexp)
       (user-error "An empty regexp matches everything, which may not be what you want"))
     (let* ((proj-root (expand-file-name (project-root proj)))
            (all-files (project-files proj))
            (all-directories (my/project--all-directories proj-root all-files))
            (all-directories-relative (seq-map (lambda (directory)
                                                 (file-relative-name directory proj-root))
                                               all-directories))
            (directory (expand-file-name
                        (completing-read
                         ;; PROMPT
                         (format-prompt "Base directory" "./")
                         ;; COLLECTION
                         (completion-table-with-metadata
                          all-directories-relative
                          '((category . project-file)))
                         ;; PREDICATE
                         nil
                         ;; REQUIRE-MATCH
                         t
                         ;; INITIAL-INPUT
                         nil
                         ;; HIST
                         t
                         ;; DEF
                         "./"
                         ;; INHERIT-INPUT-METHOD
                         nil)
                        proj-root))
            (filename-patterns (let* ((aliases (cons '("*" . "*") grep-files-aliases)))
                                 (completing-read-multiple
                                  ;; PROMPT
                                  (format-prompt "Search %s in files matching wildcard" "*" regexp)
                                  ;; TABLE
                                  (completion-table-with-metadata
                                   (mapcar #'car aliases)
                                   `((category . my/grep-files-aliases)
                                     (annotation-function . ,(lambda (candidate)
                                                               (let* ((patterns (cdr (assoc candidate aliases))))
                                                                 (concat " " patterns))))))
                                  ;; PREDICATE
                                  nil
                                  ;; REQUIRE-MATCH
                                  nil
                                  ;; INITIAL-INPUT
                                  nil
                                  ;; HIST
                                  t
                                  ;; DEF
                                  "*"
                                  ;; INHERIT-INPUT-METHOD
                                  nil))))
       (list regexp directory filename-patterns))))
  (let* ((proj (project-current t (or directory default-directory)))
         ;; Bind `default-directory' to project root so that the created xref buffer
         ;; belongs to the correct project.
         (default-directory (expand-file-name (project-root proj))))
    (when (string-empty-p regexp)
      (user-error "An empty regexp matches everything, which may not be what you want"))
    (unless directory
      (setq directory default-directory))
    ;; Assume FILENAME-PATTERNS is ("elisp" "*.el" "ts")
    ;; ("elisp" "*.el" "ts") => ("*.el" "*.el" "*.ts *.tsx")
    (let* ((filename-patterns (seq-map (lambda (pattern)
                                         (or (cdr (assoc pattern grep-files-aliases)) pattern))
                                       filename-patterns))
           ;; ("*.el" "*.el" "*.ts *.tsx") => ("*.el" "*.el" "*.ts" "*.tsx")
           (filename-patterns (seq-mapcat #'split-string filename-patterns))
           (files (project-files proj (list directory)))
           (filename-patterns-regexp (mapconcat #'wildcard-to-regexp filename-patterns "\\|"))
           (files (if (string-empty-p filename-patterns-regexp)
                      files
                    (seq-filter (lambda (file)
                                  (string-match-p filename-patterns-regexp (file-name-nondirectory file)))
                                files)))
           (buf (xref-show-xrefs
                 (lambda ()
                   ;; `project--find-regexp-in-files' uses `xref-matches-in-files',
                   ;; and `xref-matches-in-files' does not use `read-regexp-case-fold-search'
                   ;; to respect the text property case-fold.
                   ;; So we do it here.
                   (let ((case-fold-search (my/project-find-regexp--case-fold-search regexp)))
                     (project--find-regexp-in-files regexp files)))
                 nil)))
      (unless (bufferp buf)
        (error "Expected `xref-show-xrefs' to return a buffer, but got %S" buf))
      (with-current-buffer buf
        (setq my/project-find-regexp-regexp regexp))
      nil)))

;;;###autoload
(defun my/project-find-regexp-replace (to-string)
  "Prompt for TO-STRING and do `multi-file-replace-regexp-as-diff'.

This command is intended to be run in a *xref* buffer produced by
`my/project-find-regexp'."
  (interactive
   (progn
     (unless my/project-find-regexp-regexp
       (user-error "Current buffer is not a *xref* buffer produced by `my/project-find-regexp'"))
     (list (query-replace-read-to my/project-find-regexp-regexp "Replace" t))))
  (let* ((regexp my/project-find-regexp-regexp)
         ;; `my/xref-multi-file-replace-regexp-as-diff' uses `multi-file-replace-regexp-as-diff'.
         ;; `multi-file-replace-regexp-as-diff' uses `multi-file-replace-as-diff'.
         ;; `multi-file-replace-as-diff' uses `perform-replace'.
         ;; `perform-replace' is used by `query-replace-regexp'.
         ;; `query-replace-regexp' is documented to reads `case-fold-search' and `search-upper-case'.
         ;; Since case-sensitivity is determined by `my/project-find-regexp-regexp',
         ;; we bind these two variables to force a predictable behavior.
         (case-fold-search (my/project-find-regexp--case-fold-search regexp))
         (search-upper-case nil))
    (my/xref-multi-file-replace-regexp-as-diff regexp to-string)))

(provide 'my-grep-mode)
;;; my-grep-mode.el ends here
