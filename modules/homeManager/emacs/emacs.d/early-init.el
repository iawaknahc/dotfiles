;;; early-init.el --- early-init.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defun my/startup-gc-tweak ()
  "Restore `gc-cons-threshold' to a sensible value.

Print startup time, GC counts, and time elapsed in GC."
  (message "Startup: %.3fs, %d GCs, %.3fs in GC"
           (float-time (time-subtract after-init-time before-init-time))
           gcs-done gc-elapsed)
  ;; The default is 800000 B.
  ;; Set it to 16 MiB.
  (setq gc-cons-threshold (* 16 1024 1024)))

(setq gc-cons-threshold most-positive-fixnum)
(add-hook 'emacs-startup-hook #'my/startup-gc-tweak)

(provide 'early-init)
;;; early-init.el ends here
