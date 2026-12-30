;;; init-notmuch.el --- init-notmuch.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'notmuch)
(require 'ol-notmuch)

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
      '((:name "[ji] Inbox" :query "tag:inbox" :key "i")
        (:name "[ju] Unread" :query "tag:unread -tag:spam" :key "u")
        (:name "[jd] Drafts" :query "tag:draft -tag:trash" :key "d")
        (:name "[jj] Junk" :query "tag:spam" :key "j")
        (:name "[jt] Trash" :query "tag:trash" :key "t")
        (:name "[js] Sent" :query "tag:sent -tag:trash" :key "s")
        (:name "[ja] All" :query "NOT tag:trash AND NOT tag:spam" :key "a")))

;;;; Make notmuch work with lieer and mu.
;; Save the drafts in ~/Maildir/notmuch-drafts.
;; A .noindex is generated in Nix to prevent mu from indexing it.
(setq notmuch-draft-folder "notmuch-drafts")

;;;; General configuration of notmuch.
;; Make `notmuch-poll' do nothing.
(setq notmuch-poll-script "")
;; `notmuch-poll-script' is deprecated,
;; so we also rebind G from `notmuch-poll-and-refresh-this-buffer'
;; to `notmuch-refresh-this-buffer'.
(keymap-set notmuch-common-keymap "G" #'notmuch-refresh-this-buffer)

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

;; Remove `notmuch-hello-insert-footer' and `notmuch-hello-insert-search'.
(setq notmuch-hello-sections
      '(notmuch-hello-insert-header
        notmuch-hello-insert-saved-searches
        notmuch-hello-insert-recent-searches
        notmuch-hello-insert-alltags))

;; Format date
(defun my/notmuch--search-format-date (format-string plist)
  "A format function for `notmuch-search-result-format'.

FORMAT-STRING is the a `format' string.
PLIST is a notmuch thread object."
  (let* ((time (plist-get plist :timestamp))
         ;; It is Org timestamp format.
         (formatted-time (format-time-string "%Y-%m-%d %a %H:%M" time nil)))
    (propertize (format format-string formatted-time) 'face 'notmuch-search-date)))

(defun my/notmuch--tree-format-date (format-string plist)
  "A format function for variable `notmuch-tree-result-format'.

FORMAT-STRING is the a `format' string.
PLIST is a notmuch thread object."
  (let* ((time (plist-get plist :timestamp))
         (match (plist-get plist :match))
         ;; It is Org timestamp format.
         (formatted-time (format-time-string "%Y-%m-%d %a %H:%M" time nil)))
    (propertize (format format-string formatted-time) 'face (if match
                                                                'notmuch-tree-match-date-face
                                                              'notmuch-tree-no-match-date-face))))

(setq notmuch-search-result-format
      '((my/notmuch--search-format-date . "%-21.21s")
        ("authors" . "%-21s")
        ("tags" . "%-21.21s")
        ("count" . "%-8.8s")
        ("subject" . "%-.49s")))
(setq notmuch-tree-result-format
      '((my/notmuch--tree-format-date . "%-21.21s")
        ("authors" . "%-21s")
        ("tags" . "%-21.21s")
        ((("tree" . "%s")
          ("subject" . "%s"))
         . "%-.57s")))
(setq notmuch-unthreaded-result-format
      '((my/notmuch--tree-format-date . "%-21.21s")
        ("authors" . "%-21s")
        ("tags" . "%-21.21s")
        ((("subject" . "%s")) . "%-.57s")))

;; Extend prefix to be equal to top,
;; and set arrow to a space.
(setq notmuch-tree-thread-symbols
      '((prefix . "─")
        (top . "─")
        (top-tee . "┬")
        (vertical . "│")
        (vertical-tee . "├")
        (bottom . "╰")
        (arrow . " ")))

;;;; Keybindings
;; Make mouse click do not open the message.
(keymap-unset notmuch-search-mode-map "<mouse-1>" t)
(keymap-unset notmuch-tree-mode-map "<mouse-1>" t)

(provide 'init-notmuch)
;;; init-notmuch.el ends here
