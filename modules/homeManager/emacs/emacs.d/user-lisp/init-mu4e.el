;;; init-mu4e.el --- init-mu4e.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'mail-parse)

(defvar gnus-article-date-headers)
(defvar gnus-blocked-images)
(defvar gnus-default-directory)
(defvar mu4e-attachment-dir)
(defvar mu4e-bookmarks)
(defvar mu4e-change-filenames-when-moving)
(defvar mu4e-compose-context-policy)
(defvar mu4e-confirm-quit)
(defvar mu4e-contact-process-function)
(defvar mu4e-context-policy)
(defvar mu4e-contexts)
(defvar mu4e-eldoc-support)
(defvar mu4e-get-mail-command)
(defvar mu4e-header-info-custom)
(defvar mu4e-headers-advance-after-mark)
(defvar mu4e-headers-custom-markers)
(defvar mu4e-headers-date-format)
(defvar mu4e-headers-eldoc-format)
(defvar mu4e-headers-fields)
(defvar mu4e-headers-time-format)
(defvar mu4e-hide-index-messages)
(defvar mu4e-main-mode-map)
(defvar mu4e-search-include-related)
(defvar mu4e-search-skip-duplicates)
(defvar mu4e-trash-without-flag)
(defvar mu4e-update-interval)
(defvar mu4e-view-fields)
(defvar mu4e-view-scroll-to-next)
(defvar my/email-accounts)
(declare-function make-mu4e-context "mu4e-context")
(declare-function mu4e "mu4e")
(declare-function mu4e-contact-full "mu4e-contacts")
(declare-function mu4e-contact-make "mu4e-contacts")
(declare-function mu4e-context-vars "mu4e-context")
(declare-function mu4e-message-field "mu4e-message")
(declare-function mu4e-personal-address-p "mu4e-contacts")
(declare-function mu4e-personal-addresses "mu4e-contacts")
(declare-function mu4e-quit "mu4e")
(declare-function my/message-prompt-missing-multipart "my-email")
(declare-function org-read-date "org")
(declare-function sendmail-send-it "sendmail")

;;;; Connect mu4e to Emacs facilities of email.
;; Use mu4e in `compose-mail' (C-x m).
(setq mail-user-agent 'mu4e-user-agent)
;; Use `sendmail-program' to send emails.
;; `report-emacs-bug' use this function to send emails.
(setq send-mail-function #'sendmail-send-it)
;; This configures the command that the menu item Tools -> Read Mail executes.
(setq read-mail-command #'mu4e)

;;;; Tell mu4e where to write.
;; Save attachments to ~/Downloads/
(setq mu4e-attachment-dir "~/Downloads/")

;;;; Start mu4e in background and keep it running
;; Since mu4e always locks mu,
;; Running `mu index` after running mbsync will fail if
;; mu4e is also running.
;; So we have no choice but have mu4e running mbsync for us.
(setq mu4e-get-mail-command "mbsync --all --expunge")

;; Run `mu4e-get-mail-command' every 5 minutes.
(setq mu4e-update-interval 300)

(defun my/mu4e-start-in-background ()
  "Start mu4e in background."
  (mu4e t))
(add-hook 'emacs-startup-hook #'my/mu4e-start-in-background)

(defun my/mu4e-quit (&optional quit)
  "`mu4e-quit' with the meaning of prefix argument swapped.

If QUIT is non-nil, quit mu4e.
Otherwise, bury the buffer."
  (interactive "P")
  (mu4e-quit (not quit)))

(with-eval-after-load 'mu4e
  ;; Rebind q to `my/mu4e-quit' so that q without prefix argument
  ;; just bury the buffer, keep the update timer running.
  (keymap-set mu4e-main-mode-map "q" #'my/mu4e-quit))

;;;; Prevent myself from doing something wrong
;; Ask myself if I really want to send a message without HTML.
(add-hook 'message-send-hook #'my/message-prompt-missing-multipart)

;;;; Configure contexts
(defun my/mu4e-folder-for (flavor address folder)
  "Return a folder for FLAVOR, ADDRESS, and FOLDER."
  (pcase flavor
    ("gmail.com"
     (pcase folder
       ("sent"
        (format "/%s/[Gmail]/Sent Mail" address))
       ("drafts"
        (format "/%s/[Gmail]/Drafts" address))
       ("trash"
        (format "/%s/[Gmail]/Trash" address))
       ("refile"
        (format "/%s/[Gmail]/All Mail" address))
       (_
        (error "Unknown folder %S" folder))))
    ("netvigator.com"
     (pcase folder
       ("sent"
        (format "/%s/Sent" address))
       ("drafts"
        (format "/%s/Drafts" address))
       ("trash"
        (format "/%s/Trash" address))
       ("refile"
        (format "/%s/Archive" address))
       (_
        (error "Unknown folder %S" folder))))
    ("davmail"
     (pcase folder
       ("sent"
        (format "/%s/Sent" address))
       ("drafts"
        (format "/%s/Drafts" address))
       ("trash"
        (format "/%s/Trash" address))
       ("refile"
        (format "/%s/Archive" address))
       (_
        (error "Unknown folder %S" folder))))
    (_
     (error "Unknown flavor %S" flavor))))

(defun my/mu4e-maildir-shortcuts (flavor address)
  "Return maildir shortcuts for FLAVOR and ADDRESS."
  (pcase flavor
    ("gmail.com"
     `((:maildir ,(format "/%s/Inbox" address) :name ,(format "%s - Inbox" address) :key ?i)
       (:maildir ,(format "/%s/[Gmail]/All Mail" address) :name ,(format "%s - Archive" address) :key ?a)
       (:maildir ,(format "/%s/[Gmail]/Sent Mail" address) :name ,(format "%s - Sent" address) :key ?s)
       (:maildir ,(format "/%s/[Gmail]/Drafts" address) :name ,(format "%s - Drafts" address) :key ?d)
       (:maildir ,(format "/%s/[Gmail]/Trash" address) :name ,(format "%s - Trash" address) :key ?t)
       (:maildir ,(format "/%s/[Gmail]/Spam" address) :name ,(format "%s - Junk" address) :key ?j)))
    ("netvigator.com"
     `((:maildir ,(format "/%s/Inbox" address) :name ,(format "%s - Inbox" address) :key ?i)
       (:maildir ,(format "/%s/Archive" address) :name ,(format "%s - Archive" address) :key ?a)
       (:maildir ,(format "/%s/Sent" address) :name ,(format "%s - Sent" address) :key ?s)
       (:maildir ,(format "/%s/Drafts" address) :name ,(format "%s - Drafts" address) :key ?d)
       (:maildir ,(format "/%s/Trash" address) :name ,(format "%s - Trash" address) :key ?t)
       (:maildir ,(format "/%s/Junk" address) :name ,(format "%s - Junk" address) :key ?j)))
    ("davmail"
     `((:maildir ,(format "/%s/Inbox" address) :name ,(format "%s - Inbox" address) :key ?i)
       (:maildir ,(format "/%s/Archive" address) :name ,(format "%s - Archive" address) :key ?a)
       (:maildir ,(format "/%s/Sent" address) :name ,(format "%s - Sent" address) :key ?s)
       (:maildir ,(format "/%s/Drafts" address) :name ,(format "%s - Drafts" address) :key ?d)
       (:maildir ,(format "/%s/Trash" address) :name ,(format "%s - Trash" address) :key ?t)
       (:maildir ,(format "/%s/Junk" address) :name ,(format "%s - Junk" address) :key ?j)
       (:maildir ,(format "/%s/Conversation History" address) :name ,(format "%s - Conversation History" address) :key ?h)))
    (_
     (error "Unknown flavor %S" flavor))))

(defun my/mu4e-sent-messages-behavior (flavor)
  "Return `mu4e-sent-messages-behavior' for FLAVOR.

See https://www.djcbsoftware.nl/code/mu/mu4e/Sending-mail.html#Dealing-with-sent-messages"
  (pcase flavor
    ("gmail.com"
     'delete)
    (_
     'sent)))

(setq mu4e-context-policy 'pick-first)
(setq mu4e-compose-context-policy 'ask-if-none)
(with-eval-after-load 'mu4e-context
  (setq mu4e-contexts nil)
  (dolist (account my/email-accounts)
    (push (let* ((flavor (plist-get account :flavor))
                 (address (plist-get account :address)))
            (make-mu4e-context
             :name (plist-get account :context-name)
             :match-func (lambda (message)
                           (when message
                             (string-match-p
                              (rx string-start "/" (literal address) "/")
                              (mu4e-message-field message :maildir))))
             :vars `((user-full-name . ,(plist-get account :name))
                     (user-mail-address . ,address)
                     (mu4e-sent-folder . ,(my/mu4e-folder-for flavor address "sent"))
                     (mu4e-drafts-folder . ,(my/mu4e-folder-for flavor address "drafts"))
                     (mu4e-trash-folder . ,(my/mu4e-folder-for flavor address "trash"))
                     (mu4e-refile-folder . ,(my/mu4e-folder-for flavor address "refile"))
                     (mu4e-maildir-shortcuts . ,(my/mu4e-maildir-shortcuts flavor address))
                     (mu4e-sent-messages-behavior . ,(my/mu4e-sent-messages-behavior flavor)))))
          mu4e-contexts))
  (setq mu4e-contexts (reverse mu4e-contexts)))

;;;; Privacy related configuration
;; FIXME: In mu4e 1.14.4, the generated HTML has CSP hard-coded to disallow loading images,
;; regardless of the value of `gnus-blocked-images'.
;; FIXME: In mu4e 1.14.5, migrate from `gnus-blocked-images' to `mu4e-view-remote-image-policy'.
;; See https://github.com/djcb/mu/commit/3077400035f2330deb4def519f92960df47a4309
;; Load remote images.
(setq gnus-blocked-images nil)

;;;; General configuration of mu4e
;; Do not ask when quitting mu4e.
(setq mu4e-confirm-quit nil)
;; Do not echo messages to echo area.
(setq mu4e-hide-index-messages t)
;; Do not move to the next message when scrolled to the end of a message.
(setq mu4e-view-scroll-to-next nil)
;; Show the Date: header three times, in different forms.
;; 1. The original header.
;; 2. The original header converted to local timezone.
;; 3. The lapsed time in human readable form.
(setq gnus-article-date-headers '(original local lapsed))
;; Configure how mu4e display date and time.
(setq mu4e-headers-date-format "%F") ; 2006-01-02
(setq mu4e-headers-time-format "%T") ; 03:04:05

;;;; Configure custom headers
(with-eval-after-load 'mu4e
  (add-to-list
   'mu4e-header-info-custom
   '(:maildir-first-component
     :name "Mailbox"
     :shortname "Mailbox"
     :help "The first path component of :maildir"
     :function (lambda (msg)
                 (let* ((maildir (mu4e-message-field msg :maildir)))
                   (nth 1 (file-name-split maildir))))))

  (add-to-list
   'mu4e-header-info-custom
   '(:datetime-local
     :name "Date"
     :shortname "Date"
     :help "The date of the message in local timezone"
     :function (lambda (msg)
                 (let* ((encoded-time (mu4e-message-field msg :date)))
                   (format-time-string "%F %T" encoded-time)))))

  (add-to-list
   'mu4e-header-info-custom
   '(:path-abbreviated
     :name "Path"
     :shortname "Path"
     :help "Abbreviated path to the message on the filesystem"
     :function (lambda (msg)
                 (let* ((path (mu4e-message-field msg :path)))
                   (abbreviate-file-name path))))))
;; Configure the columns in the headers view.
(setq mu4e-headers-fields
      `((:maildir-first-component . 30)
        (:datetime-local . ,(length "2006-01-02 03:04:05"))
        (:flags . 6)
        (:from . 30)
        (:subject . nil)))
;; Configure the header of the message view.
(setq mu4e-view-fields
      `(:from
        :to
        :cc
        :bcc
        :subject
        :mailing-list
        :date
        :flags
        :tags
        :labels
        :message-id
        :maildir
        :path-abbreviated))

;;;; Configure mu4e bookmarks
(setq mu4e-bookmarks
      '((:name
         "Unread non-junk messages"
         ;; Sometimes I would accidentally trash an unread message in the inbox.
         ;; That will cause me to miss a message.
         :query "flag:unread AND NOT maildir:/[jJ]unk/ AND NOT maildir:/[sS]pam/"
         :key ?u
         ;; Make this favorite.
         ;; This will be used in the global modeline.
         ;; See https://www.djcbsoftware.nl/code/mu/mu4e/Modeline.html#Favorite-bookmark-modeline-item
         :favorite t)
        (:name
         "Draft messages"
         :query "maildir:/[dD]rafts?/"
         :key ?d)
        (:name
         "Junk messages"
         :query "maildir:/[jJ]unk/ OR maildir:/[sS]pam/"
         :key ?j)
        (:name
         "Trashed messages"
         :query "maildir:/[tT]rash/"
         :key ?t)))

;;;; Configure custom marking
(defun my/mu4e-read-time ()
  "Use `org-read-date' to get a Emacs time value."
  (require 'org)
  (org-read-date nil t))

(defun my/mu4e-read-maildir ()
  "Prompt the user to select one of all maildirs."
  (let* ((maildirs (seq-mapcat (lambda (context)
                                 (let* ((vars (mu4e-context-vars context))
                                        (maildir-shortcuts (alist-get 'mu4e-maildir-shortcuts vars))
                                        (maildirs (seq-map (lambda (shortcut)
                                                             (plist-get shortcut :maildir))
                                                           maildir-shortcuts)))
                                   (remq nil maildirs)))
                               mu4e-contexts)))
    (completing-read
     (format-prompt "Maildir" nil)
     maildirs
     nil
     :require-match
     nil
     :no-hist)))

(setq mu4e-headers-custom-markers
      ;; "Older than" and "Newer than" are actually builtins.
      ;; But it uses `mu4e-get-time-date' to read a date from me.
      ;; I prefer using `org-read-date' instead.
      ;; So they are redefined here.
      '(("Older than"
         (lambda (msg date) (time-less-p (mu4e-message-field msg :date) date))
         my/mu4e-read-time)
        ("Newer than"
         (lambda (msg date) (time-less-p date (mu4e-message-field msg :date)))
         my/mu4e-read-time)
        ("Maildir"
         (lambda (msg maildir) (string= maildir (mu4e-message-field msg :maildir)))
         my/mu4e-read-maildir)))

;;;; mu4e and Eldoc
;; Show more information in the echo area via Eldoc.
(setq mu4e-eldoc-support t)
;; %F is the stringified Lisp form of flags, for example, (seen personal).
;; %s is the subject.
(setq mu4e-headers-eldoc-format "%F %s")

;;;; Various specific tweaks

;;;; Fix `default-directory' in email related buffers.
;; Set `default-directory' in Gnus buffers.
;; So these buffers do not inherit `default-directory' from current buffer.
(setq gnus-default-directory "~/Maildir/")

;;;; Fix the alignment of the header in the headers view.
(defun my/mu4e-headers-found-hook ()
  "Fix the alignment of the header in the headers view.
This is required because we set `left-margin-width' to 2 globally,
which mu4e does not account for.

Although the documentation says we should add a hook to
`mu4e-headers-mode-hook', `header-line-format' was actually set
before `mu4e-headers-found-hook' is run.
See https://github.com/djcb/mu/blob/v1.14.3/mu4e/mu4e.texi#L4996
and https://github.com/djcb/mu/blob/v1.14.3/mu4e/mu4e-headers.el#L888"
  (push '(:eval (make-string left-margin-width ?\s)) header-line-format))
(add-hook 'mu4e-headers-found-hook #'my/mu4e-headers-found-hook)

;;;; Fix compatibility issues between mu4e and mbsync.
;; When trashing a message, just move it to the trash directory without
;; setting the T flag.
;; This option was introduced to address the issue
;; https://github.com/djcb/mu/issues/1136
;;
;; When mu4e-trash-without-flag is nil, mu4e moves the message to the trash folder
;; and adds the T flag.
;; mbsync then sees two unrelated changes:
;; - In the trash folder, a new message has the T flag.
;;   When Expunge is None, mbsync uploads it (with \Deleted).
;;   Otherwise, mbsync does not upload it.
;;   When Expunge is Near or Both, mbsync also deletes it locally.
;; - In the source folder, a message that disappeared.
;;   With Sync Push Gone, mbsync marks it as \Deleted on the far side,
;;   and Expunge Far or Both expunges it.
;;   What that does depends on the server:
;;   - Hotmail (DavMail): Graph DELETE, so it is gone everywhere.
;;   - Gmail (expunge setting "Archive"): it leaves Inbox but stays
;;     in All Mail instead of moving to Trash.
;;
;; Therefore, setting this to t can prevent bad things from happening.
(setq mu4e-trash-without-flag t)
;; mbsync puts UID in the filename.
;; Moving a mail without changing filename may retain a stale UID.
(setq mu4e-change-filenames-when-moving t)

;;;; Fix compatibility issues between mu4e and Gmail.
;; Gmail represents labels as directories.
;; So the same mail can appear in multiple directories.
;; Accept that fact and show them all.
(setq mu4e-search-skip-duplicates nil)

;;;; Make sure only messages physically in the inbox are shown there.
;; By default, when `mu4e-search-include-related' is t,
;; forwarded messages in another maildir (for example, Sent Mail) appears in Inbox.
;; This is very confusing.
;; If we really want to see the thread of a particular message,
;; we should invoke `mu4e-action-show-thread', which is bound to "a s" in the headers view.
(setq mu4e-search-include-related nil)

;;;; Completions
(defun my/mu4e--own-local-parts ()
  "Return the downcased local parts of my plain personal addresses."
  (seq-map (lambda (address)
             (downcase (car (string-split address "@"))))
           (mu4e-personal-addresses t)))

(defun my/mu4e--contains-own-local-part-p (string)
  "Return non-nil if STRING contains the local part of a personal address."
  (let ((string (downcase string)))
    (seq-some (lambda (local-part)
                (string-search local-part string))
              (my/mu4e--own-local-parts))))

(defun my/mu4e-contact-process-function (addr-spec)
  "Lower the address part in ADDR-SPEC and drop unwanted contacts."
  (pcase-let* ((`(,address . ,name) (mail-header-parse-address-lax addr-spec)))
    ;; Lower the address part so that there is no candidates with uppercase addresses.
    ;; The following code also assumes address is in lowercase.
    (setq address (downcase address))
    (cond
     ;; The default implementation excludes any address with "reply".
     ((string-search "reply" address)
      nil)
     ;; If it matches one of my personal address,
     ;; it is definitely a contact.
     ((mu4e-personal-address-p address)
      (mu4e-contact-full (mu4e-contact-make name address)))
     ;; Spam using my local part in its name,
     ;; e.g. "mylocalpart <some@spam.address>",
     ;; or "🤑 mylocalpart 🤑 <some@spam.address>".
     ((and name (my/mu4e--contains-own-local-part-p name))
      nil)
     ;; Spam using my local part in its own local part, with no name.
     ((and (not name)
           (my/mu4e--contains-own-local-part-p (car (string-split address "@"))))
      nil)
     (t
      (mu4e-contact-full (mu4e-contact-make name address))))))

(setq mu4e-contact-process-function #'my/mu4e-contact-process-function)

;;;; Footer
(provide 'init-mu4e)
;;; init-mu4e.el ends here
