#!/usr/bin/env -S emacs --quick --script
;;; -*- lexical-binding: t; -*-

(require 'bytecomp)
(require 'loadhist)
(require 'cl-lib)
(setq byte-compile-dest-file-function (lambda (_) (make-temp-file "bc-")))
(setq byte-compile-error-on-warn t)

(defun my--built-in-feature-p (feature)
  (let ((file (feature-file feature)))
    (or (null file) (file-in-directory-p file lisp-directory))))

(let ((before (make-hash-table :test #'eq))
      (failed nil))
  ;; Add third party packages to `load-path',
  ;; and load *-autoloads files.
  ;; This ensures the files being byte-compiled
  ;; can use an autoloaded symbol without `require'.
  (package-activate-all)

  ;; `before' can contain the following:
  ;; 1. Built-in features loaded at startup or by `package-activate-all'.
  ;; 2. *-autoloads in `load-path'.
  ;; 3. Other built-in features loaded by a file being byte-compiled, like calendar.el.
  (dolist (feature features)
    (puthash feature t before))

  (dolist (file command-line-args-left)
    ;; Add the directory of this file to `load-path'.
    (add-to-list 'load-path (file-name-directory (expand-file-name file)))

    ;; Stub functions that a feature can use to leave side effects, and
    ;; then byte-compile the file.
    (unless (cl-letf (((symbol-function 'add-hook) #'ignore)
                      ((symbol-function 'advice-add) #'ignore)
                      ((symbol-function 'eval-after-load) #'ignore))
              (byte-compile-file file))
      (push file failed))

    ;; See what additional features got loaded.
    ;; Unload them if they are not built-in.
    (dolist (feature (seq-remove (lambda (f) (gethash f before)) features))
      (if (my--built-in-feature-p feature)
          (puthash feature t before)
        (condition-case err
            (unload-feature feature t)
          (error (message "unload %s: %S" feature err))))))

  (setq command-line-args-left nil)
  (kill-emacs (if failed 1 0)))
