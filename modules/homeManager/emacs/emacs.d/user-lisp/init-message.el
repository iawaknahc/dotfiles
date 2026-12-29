;;; init-message.el --- init-message.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'mail-extr)
(require 'message)
(require 'mu4e-compose)
(require 'mu4e-context)
(require 'notmuch-lib)
(require 'notmuch-mua)
(require 'seq)
(require 'sendmail)

(declare-function my/message-prompt-missing-multipart "my-email")
(declare-function my/message-prompt-missing-subject "my-email")

;;;; A custom mail user agent that delegates to mu4e and notmuch.

(defun my/mua--notmuch-addresses ()
  "Return a list of notmuch addresses."
  (cons (notmuch-user-primary-email) (notmuch-user-other-email)))

(defun my/mua--mu4e-context-for (address)
  "Return the mu4e context for ADDRESS.

Return nil if no context is associated with ADDRESS."
  (seq-find (lambda (ctx)
              (equal (alist-get 'user-mail-address (mu4e-context-vars ctx)) address))
            mu4e-contexts))

(defun my/mua--candidates ()
  "Return a list of From: headers."
  (append
   (seq-map (lambda (addr) (message-make-from (notmuch-user-name) addr))
            (my/mua--notmuch-addresses))
   (seq-map (lambda (ctx)
              (let ((vars (mu4e-context-vars ctx)))
                (message-make-from (alist-get 'user-full-name vars)
                                   (alist-get 'user-mail-address vars))))
            mu4e-contexts)))

(defun my/mua-compose (&optional to subject other-headers &rest args)
  "Prompt for From, and delegate to either mu4e or notmuch.

TO, SUBJECT, OTHER-HEADERS, and ARGS are forwarded."
  (let* ((from (completing-read "From: " (my/mua--candidates) nil t))
         (address (cadr (mail-extract-address-components from))))
    (cond
     ((member address (my/mua--notmuch-addresses))
      (apply #'notmuch-mua-mail to subject
             (cons (cons 'From from) other-headers) args))
     ((my/mua--mu4e-context-for address)
      (mu4e-context-switch nil (mu4e-context-name (my/mua--mu4e-context-for address)))
      ;; Keep mu4e from switching again when it prepares the draft.
      (let ((mu4e-compose-context-policy nil))
        (apply #'mu4e-compose-new to subject other-headers args)))
     (t (error "No mail client owns %s" address)))))

(defun my/mua-send-and-exit (&optional arg)
  "The SENDFUNC of `my/mail-user-agent'.

ARG is forwarded."
  (interactive "P")
  (if (derived-mode-p 'notmuch-message-mode)
      (notmuch-mua-send-and-exit arg)
    (message-send-and-exit arg)))

(defun my/mua-kill-buffer ()
  "The ABORTFUNC of `my/mail-user-agent'."
  (interactive)
  (if (derived-mode-p 'notmuch-message-mode)
      (notmuch-mua-kill-buffer)
    (message-kill-buffer)))

(define-mail-user-agent 'my/mail-user-agent
  #'my/mua-compose
  #'my/mua-send-and-exit
  #'my/mua-kill-buffer
  'message-send-hook)

;;;; Options

;; Use a agent that delegates to either mu4e or notmuch in `compose-mail' (C-x m).
(setq mail-user-agent 'my/mail-user-agent)
;; Use `sendmail-program' to send emails.
;; `report-emacs-bug' use this function to send emails.
(setq send-mail-function #'sendmail-send-it)
;; Use the From: header to determine the sender.
(setq message-sendmail-envelope-from 'header)
(setq mail-envelope-from 'header)
;; We have both mu4e and notmuch.
(setq read-mail-command #'ignore)

;;;; Prevent myself from doing something wrong
;; Ask myself if I really want to send a message without HTML.
(add-hook 'message-send-hook #'my/message-prompt-missing-multipart)
;; Ask myself if I really want to send a message without a subject.
(add-hook 'message-send-hook #'my/message-prompt-missing-subject)

;;;; Footer
(provide 'init-message)
;;; init-message.el ends here
