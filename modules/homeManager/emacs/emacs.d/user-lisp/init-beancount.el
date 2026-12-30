;;; init-beancount.el --- init-beancount.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'treesit)
(defvar beancount-ts-mode-map)
(defvar org-store-link-plist)

;;;; Beancount and mu4e and notmuch.
(defun my/beancount--get-message-time-from-org-link-plist ()
  "Get a `decode-time' value from `org-store-link-plist'.

Return nil if `org-store-link-plist' is neither a mu4e link nor a notmuch link."
  (when org-store-link-plist
    (pcase (plist-get org-store-link-plist :type)
      ("mu4e"
       (let* ((time-string-local (plist-get org-store-link-plist :date))
              (decoded-time (parse-time-string time-string-local 'integer)))
         decoded-time))
      ("notmuch"
       (let* ((date-header (plist-get org-store-link-plist :date))
              (decoded (parse-time-string date-header 'integer)))
         (unless (decoded-time-zone decoded)
           (error "Date header has no zone: %S" date-header))
         (decode-time (encode-time decoded) nil 'integer))))))

(defun my/beancount--get-subject-from-org-link-plist ()
  "Get the subject from `org-store-link-plist'.

Return nil if `org-store-link-plist' is neither a mu4e link nor a notmuch link."
  (when org-store-link-plist
    (pcase (plist-get org-store-link-plist :type)
      ("mu4e"
       (plist-get org-store-link-plist :subject))
      ("notmuch"
       (plist-get org-store-link-plist :subject)))))

(defun my/beancount-set-time-at-point ()
  "Set a `decode-time' value to transaction at point.

The `decode-time' value is from
`my/beancount--get-message-time-from-org-link-plist'."
  (interactive)
  (let* (feedback subject)
    (when-let* (((derived-mode-p 'beancount-ts-mode))
                (decoded-time (my/beancount--get-message-time-from-org-link-plist))
                (transaction (treesit-defun-at-point))
                ((string= "transaction" (treesit-node-type transaction))))
      (setq subject (my/beancount--get-subject-from-org-link-plist))
      (when-let* ((date (treesit-node-child-by-field-name transaction "date"))
                  (formatted-date (format
                                   "%04d-%02d-%02d"
                                   (decoded-time-year decoded-time)
                                   (decoded-time-month decoded-time)
                                   (decoded-time-day decoded-time))))
        (replace-region-contents
         (treesit-node-start date)
         (treesit-node-end date)
         formatted-date
         ;; Fall back to `delete-region' and `insert-buffer-substring',
         ;; so the edit is within one undo.
         0)
        (push (format "Set date to %s" formatted-date) feedback))
      (dolist (child (treesit-node-children transaction :named))
        (when-let* (((string= "key_value" (treesit-node-type child)))
                    (key (treesit-node-child child 0 :named))
                    (value (treesit-node-child child 1 :named))
                    ((string= "time" (treesit-node-text key)))
                    (formatted-time (format
                                     "\"%02d:%02d\""
                                     (decoded-time-hour decoded-time)
                                     (decoded-time-minute decoded-time))))
          (replace-region-contents
           (treesit-node-start value)
           (treesit-node-end value)
           formatted-time
           ;; Fall back to `delete-region' and `insert-buffer-substring',
           ;; so the edit is within one undo.
           0)
          (push (format "Set time to %s" formatted-time) feedback))))
    (if feedback
        (progn
          (when subject
            (push (format "From %s" subject) feedback))
          (message "%s" (string-join (nreverse feedback) "\n")))
      (message "No transaction at point or `org-store-link-plist' is neither a mu4e link nor a notmuch link"))))

;;;; Beancount and Tempel
(defun my/beancount-load-tempel-snippets-in-beancount-directory ()
  "Use `load-file' to load the file ~/beancount/tempel-snippets.el."
  (when-let* ((file (expand-file-name "~/beancount/tempel-snippets.el"))
              (_ (file-readable-p file)))
    (load-file file)
    (message "Loaded snippets in %S file" file)))
(add-hook 'after-init-hook #'my/beancount-load-tempel-snippets-in-beancount-directory)

;;;; Keybindings
(with-eval-after-load 'beancount-ts-mode
  (keymap-set beancount-ts-mode-map "C-c C-c" #'my/beancount-set-time-at-point))

;;;; Footer
(provide 'init-beancount)
;;; init-beancount.el ends here
