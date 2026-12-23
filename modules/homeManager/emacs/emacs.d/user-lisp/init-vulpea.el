;;; init-vulpea.el --- init-vulpea.el -*- lexical-binding: t; -*-
;;; Commentary:
;;
;; vulpea has 2 main entrypoints, namely `vulpea-find' and `vulpea-insert'.
;; `vulpea-find' is bound in the global keymap.
;; `vulpea-insert' is replaced by `org-insert-link-global'.
;;
;;; Code:

(require 'subr-x)
(require 'org-macs)
(require 'calendar)
(require 'org-id)
(require 'denote)

(defvar org-directory)
(defvar vulpea-create-default-function)
(defvar vulpea-db-async-extraction)
(defvar vulpea-db-index-plain-links)
(defvar vulpea-db-parse-method)
(defvar vulpea-db-sync-directories)
(defvar vulpea-db-sync-external-method)
(defvar vulpea-default-notes-directory)
(defvar vulpea-select-describe-fn)
(defvar vulpea-select-match-ids)
(defvar vulpea-ui-fast-parse)
(declare-function org-id-description "org-id")
(declare-function vulpea-db-autosync-mode "vulpea-db-sync")
(declare-function vulpea-db-get-by-id "vulpea-db-query")
(declare-function vulpea-find "vulpea")
(declare-function vulpea-note-title "vulpea-note" t t)
(declare-function vulpea-schema-flymake-mode "vulpea-schema-flymake")
(declare-function vulpea-select-describe-outline-full "vulpea-select")
(declare-function vulpea-ui-sidebar-toggle "vulpea-ui")

;;;; Options
(setq vulpea-db-sync-directories (list "~/org/"))
(setq vulpea-default-notes-directory "~/org/")

;; Use fswatch instead of polling to watch external changes.
(setq vulpea-db-sync-external-method 'fswatch)
;; Fully async indexing.
(setq vulpea-db-async-extraction 'full)
;; Do not index links without square brackets.
(setq vulpea-db-index-plain-links nil)
;; Skip `org-mode-hook' while indexing.
;; See also `vulpea-ui-fast-parse'.
(setq vulpea-db-parse-method 'single-temp-buffer)
;; Skip `org-mode-hook' while parsing.
;; See also `vulpea-db-parse-method'.
(setq vulpea-ui-fast-parse t)

(setq vulpea-create-default-function #'my/vulpea-create-default-function)

;; Prevent typing the word "org" from matching all notes.
;; It is because "org_" is used as the prefix of all IDs.
(setq vulpea-select-match-ids nil)
;; Show "Filename -> Parent Heading -> Note Title" for heading notes.
(setq vulpea-select-describe-fn #'vulpea-select-describe-outline-full)

;;;; Turn on auto sync
(vulpea-db-autosync-mode 1)

;;;; Validate notes against schema via flymake.
(add-hook 'org-mode-hook #'vulpea-schema-flymake-mode)

(defun my/vulpea-create-default-function (title)
  "See `vulpea-create-default-function'.

TITLE will be processed by Denote."
  ;; codespell:ignore-next-line sluggify
  (let* ((title-processed (denote-sluggify-title title))
         (id (org-id-new))
         (filename (file-name-nondirectory (denote-format-file-name
                                            "/"
                                            id
                                            nil
                                            title-processed
                                            ".org"
                                            ""))))
    (list
     ;; Specifying :title forces vulpea to write #+title.
     :title title
     :file-name filename
     ;; Denote expects the ID in #+identifier.
     :head (format "#+identifier: %s" id)
     :properties '(("CREATED" . "%<[%Y-%m-%d %a %H:%M]>")))))

(defun my/vulpea-load-schema-in-org-directory ()
  "Use `load-file' to load the file local-schemas.el in `org-directory'."
  (when-let* ((_ org-directory)
              (schema-file (expand-file-name "local-schemas.el" org-directory))
              (_ (file-readable-p schema-file)))
    (load-file schema-file)
    (message "Loaded schema file %S in org-directory %S" schema-file org-directory)))
(add-hook 'after-init-hook #'my/vulpea-load-schema-in-org-directory)

;;;; Keymap
;; `vulpea-find' is used to open notes or create a new note.
(keymap-global-set "C-c o" #'vulpea-find)
(defun my/vulpea-ctrl-c-ctrl-c-toggle-sidebar ()
  "\\[org-ctrl-c-ctrl-c] anywhere in a Org buffer to toggle vulpea sidebar."
  (vulpea-ui-sidebar-toggle)
  t)
(add-hook 'org-ctrl-c-ctrl-c-final-hook #'my/vulpea-ctrl-c-ctrl-c-toggle-sidebar)

;;;; Work around some Org bugs
(defun my/org-id-description (link desc)
  "Replace the buggy implementation of `org-id-description'.
The bug is that `org-id-description' will error if ID is a file-level ID.

DESC is returned if it is non-empty.
Otherwise, ID will be extracted from LINK and query vulpea for the title."
  (or (org-string-nw-p desc)
      (let ((id (string-remove-prefix "id:" link)))
        (if-let* ((note (vulpea-db-get-by-id id)))
            (vulpea-note-title note)
          (user-error "No vulpea note with ID %s" id)))))
(advice-add #'org-id-description :override #'my/org-id-description)

(provide 'init-vulpea)
;;; init-vulpea.el ends here
