;;; init-kill-ring.el --- init-kill-ring.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

;; Save the clipboard content into kill ring before replacing it.
;; Setting this to t solve the following problem:
;; 1. Copy some text from another application.
;; 2. Invoke `consult-yank-pop'.
;; 3. The text does not appear in the candidate list.
(setq save-interprogram-paste-before-kill t)
;; Pasting an older entry in kill ring does not rotate the entries.
(setq yank-from-kill-ring-rotate nil)
(setq kill-do-not-save-duplicates t)

(provide 'init-kill-ring)
;;; init-kill-ring.el ends here
