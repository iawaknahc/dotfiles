;;; init-notmuch.el --- init-notmuch.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defvar notmuch-archive-tags)
(defvar notmuch-column-control)
(defvar notmuch-draft-folder)
(defvar notmuch-fcc-dirs)
(defvar notmuch-hello-sections)
(defvar notmuch-saved-searches)
(defvar notmuch-search-oldest-first)
(defvar notmuch-show-all-tags-list)
(defvar notmuch-show-empty-saved-searches)
(defvar notmuch-show-logo)
(defvar notmuch-show-mark-read-tags)
(defvar notmuch-tagging-keys)

;;;; Make notmuch work with Gmail.
;; Gmail saves a copy of sent email
;; when the email was sent via SMTP.
;; So we do not need to save them.
(setq notmuch-fcc-dirs nil)

;; Ensure tag operations compatible with Gmail.
(setq notmuch-archive-tags '("-inbox"))
(setq notmuch-show-mark-read-tags '("-unread"))
(setq notmuch-tagging-keys
      '(("a" notmuch-archive-tags "Archive")
        ("u" notmuch-show-mark-read-tags "Mark read")
        ("f" ("+flagged") "Flag")
        ("s" ("+spam" "-inbox") "Mark as spam")
        ("d" ("+trash" "-inbox" "-unread") "Delete")))

(setq notmuch-saved-searches
      '((:name "[i]nbox" :query "tag:inbox" :key "i")
        (:name "[u]nread non-spam" :query "tag:unread AND NOT tag:spam" :key "u")
        (:name "[s]ent" :query "tag:sent" :key "s")
        (:name "[d]rafts" :query "tag:draft" :key "d")
        (:name "[a]ll" :query "*" :key "a")))

;;;; Make notmuch work with lieer and mu.
;; Save the drafts in ~/Maildir/notmuch-drafts.
;; A .noindex is generated in Nix to prevent mu from indexing it.
(setq notmuch-draft-folder "notmuch-drafts")

;;;; General configuration of notmuch.
;; Hide the logo in `notmuch-hello-insert-header'.
(setq notmuch-show-logo nil)

;; New messages come first.
(setq-default notmuch-search-oldest-first nil)

;; Always show all entries in `notmuch-saved-searches'.
(setq notmuch-show-empty-saved-searches t)

;; Show one saved search or tag per line in
;; `notmuch-hello-insert-saved-searches' and
;; `notmuch-hello-insert-alltags'.
(setq notmuch-column-control 1.0)

;; Expand `notmuch-hello-insert-alltags' by default.
(setq notmuch-show-all-tags-list t)

(setq notmuch-hello-sections
      '(notmuch-hello-insert-header
        notmuch-hello-insert-saved-searches
        notmuch-hello-insert-recent-searches
        notmuch-hello-insert-alltags))

(provide 'init-notmuch)
;;; init-notmuch.el ends here
