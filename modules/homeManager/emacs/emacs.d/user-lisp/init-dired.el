;;; init-dired.el --- init-dired.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defvar dired-auto-revert-buffer)
(defvar dired-dwim-target)
(defvar dired-hide-details-hide-information-lines)
(defvar dired-hide-details-hide-symlink-targets)
(defvar dired-hide-details-preserved-columns)
(defvar dired-kill-when-opening-new-dired-buffer)
(defvar dired-mode-map)
(defvar dired-omit-extensions)
(defvar dired-omit-files)
(defvar ls-lisp-format-time-list)
(defvar ls-lisp-use-insert-directory-program)
(defvar ls-lisp-use-localized-time-format)
(declare-function dired-click-to-select-mode "dired")
(declare-function dired-create-empty-file "dired-aux")
(declare-function dired-hide-details-mode "dired")
(declare-function dired-omit-mode "dired-x")

;; Use the Elisp implementation of ls.
;; Note that it is used both locally and for TRAMP.
(setq ls-lisp-use-insert-directory-program nil)
;; If there is a space in the time, `dired-hide-details-mode'
;; will consider the time as 2 columns.
;; Thus, we use "T" instead of a space.
(setq ls-lisp-format-time-list '("%Y-%m-%dT%H:%M" "%Y-%m-%dT%H:%M"))
;; Always use `ls-lisp-format-time-list'.
(setq ls-lisp-use-localized-time-format t)
(require 'ls-lisp)

;; Specify the switches supported by ls-lisp.
;; See https://github.com/emacs-mirror/emacs/blob/emacs-31.1/lisp/ls-lisp.el#L879
(setq dired-listing-switches "--almost-all --classify --human-readable --group-directories-first")

;; `dired-kill-when-opening-new-dired-buffer' is used to be t,
;; in order to keep Dired from creating too many buffers.
;; But Ibuffer is configured to have a Dired group.
;; It is easy to kill all Dired buffers at once.
;; On the other hand, marks and inserted subdirectories
;; are preserved if the buffer is not killed.
;;(setq dired-kill-when-opening-new-dired-buffer t)

;; Revert the buffer when the buffer is revisited.
(setq dired-auto-revert-buffer t)
;; When open two Dired buffers side by side,
;; guess the target to be the another buffer.
(setq dired-dwim-target t)
(setq dired-hide-details-hide-symlink-targets t)
(setq dired-hide-details-hide-information-lines t)
;; When -l is given, according to POSIX,
;; 7 columns are generated.
;; - Column 1 is file mode (permissions).
;; - Column 2 is number of links.
;; - Column 3 is owner.
;; - Column 4 is group.
;; - Column 5 is size.
;; - Column 6 is time.
;;   This column can be customized by `ls-lisp-format-time-list'.
;;   If there is a space in the format string, `dired-hide-details-mode'
;;   will consider the time as 2 columns.
;; - Column 7 is path name.
(setq dired-hide-details-preserved-columns '(7))
;; Never omit files by extensions.
(setq dired-omit-extensions nil)
;; Only omit hidden files.
(setq dired-omit-files (rx (|
                            ;; Hidden files
                            (seq string-start "." (+ not-newline) string-end))))

(with-eval-after-load 'dired
  ;; For unknown reason, this command is not bound by default.
  ;; Given that c, C, n, N are bound already in dired-mode,
  ;; we bind it to C-c C-c
  (keymap-set dired-mode-map "C-c C-c" #'dired-create-empty-file)
  ;; ( is bound to `dired-hide-details-mode', so
  ;; it follows naturally that ) is bound to `dired-omit-mode'.
  (keymap-set dired-mode-map ")" #'dired-omit-mode)
  (add-hook 'dired-mode-hook #'dired-omit-mode)
  (add-hook 'dired-mode-hook #'dired-hide-details-mode)
  ;; When the file name is long, clicking it to split a window is just annoying.
  ;; Use the official way to disable `dired-mouse-find-file-other-window',
  ;; while making the mouse click still useful.
  (add-hook 'dired-mode-hook #'dired-click-to-select-mode))

(provide 'init-dired)
;;; init-dired.el ends here
