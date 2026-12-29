;;; my-email.el --- my-email.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'message)
(require 'xml)

(defun my/email-plaintext-to-html (plaintext)
  "Turn PLAINTEXT into HTML."
  (concat
   "<!DOCTYPE html>\n"
   "<html><head><meta charset=\"utf-8\"></head>\n"
   "<body style=\"margin: 0; background-color: #ffffff;\">\n"
   "<pre style=\"margin: 0; white-space: pre-wrap; overflow-wrap: break-word; font-family: monospace; color: #000000; background-color: #ffffff;\">"
   (xml-escape-string plaintext)
   "</pre></body></html>\n"))

;;;###autoload
(defun my/email-add-multipart-html ()
  "Turn the plaintext body into multipart/alternative with an HTML part."
  (interactive)
  (save-excursion
    (message-goto-body)
    (let* ((beg (point))
           (plaintext (buffer-substring-no-properties beg (point-max))))
      (when (string-match-p "<#" plaintext)
        (user-error "The body contains MML tags already"))
      (delete-region beg (point-max))
      (insert
       "<#multipart type=alternative>\n"
       "<#part type=text/plain>\n"
       plaintext
       "<#part type=text/html>\n"
       (my/email-plaintext-to-html plaintext)
       "<#/multipart>\n"))))

;;;###autoload
(defun my/message-prompt-missing-multipart ()
  "Ask before sending a message without a multipart/alternative part."
  (save-excursion
    (message-goto-body)
    (unless (or (re-search-forward "^<#multipart type=alternative>" nil t)
                (yes-or-no-p "No multipart found in body.  Send as plaintext only? "))
      (user-error "Sending aborted"))))

;;;###autoload
(defun my/message-prompt-missing-subject ()
  "Ask before sending a message without a subject."
  (unless (or (message-field-value "Subject")
              (yes-or-no-p "Subject is empty.  Send anyway? "))
    (user-error "Sending aborted")))

(provide 'my-email)
;;; my-email.el ends here
