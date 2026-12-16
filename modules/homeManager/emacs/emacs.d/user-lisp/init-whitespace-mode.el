;;; init-whitespace-mode.el --- init-whitespace-mode.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defvar whitespace-action)
(defvar whitespace-line-column)
(defvar whitespace-style)

;; Turn on `whitespace-mode'.
(add-hook 'conf-mode-hook #'whitespace-mode)
(add-hook 'prog-mode-hook #'whitespace-mode)
(add-hook 'text-mode-hook #'whitespace-mode)

;; Set this to a very large value so that long lines are not highlighted by default.
;; To have long lines highlighted, do this:
;; 1. (setq whitespace-line-column 80)
;; 2. (whitespace-mode -1)
;; 3. (whitespace-mode 1)
(setq whitespace-line-column 1000)

;; I used to use whitespace-mode to visualize whitespaces.
;; But its mechanism is based on display-table, all whitespaces in the buffer are visualized.
;; That is too noisy.
;; To encounter the noise, I hacked the face to make the foreground the same as normal background.
;; But this hack fails when the background is not normal background, for example, in Ediff and git-commit buffer.
(setq whitespace-style
      '(
        ;; According to the documentation, this symbol must be present for the rest to take effect.
        face

        ;; Highlight trailing whitespaces with face `whitespace-trailing'.
        trailing
        ;; Highlight the tail of long line with face `whitespace-line'.
        lines-tail
        ;; Highlight missing newline at end of buffer with face `whitespace-trailing'.
        missing-newline-at-eof
        ;; Highlight blank lines at the beginning or the end of buffer with face `whitespace-empty'.
        empty

        ;; When `indent-tabs-mode' is non-nil, highlight `tab-width' or more spaces
        ;; at the beginning of the line with face `whitespace-indentation'.
        ;; When `indent-tabs-mode' is nil, highlight tabs
        ;; at the beginning of the line with face `whitespace-indentation'.
        indentation
        ;; When `indent-tabs-mode' is non-nil, highlight spaces before tab
        ;; with face `whitespace-space-before-tab'.
        ;; When `indent-tabs-mode' is nil, highlight tabs
        ;; with face `whitespace-space-before-tab'.
        space-before-tab
        ;; When `indent-tabs-mode' is non-nil, highlight `tab-width' or more spaces
        ;; after a tab with face `whitespace-space-after-tab'.
        ;; When `indent-tabs-mode' is nil, highlight tabs
        ;; with face `whitespace-space-after-tab'.
        space-after-tab

        ;; I found it quite distracting in a file with `indent-tabs-mode' on and `tab-width' being 8.
        ;;big-indent
        ))

;; `cleanup' means cleanup bogus whitespace when `whitespace-mode' is turned on.
;; It is not included because the Git commit message buffer is in `text-mode'.
;; The buffer begins with an empty line.
;; Having cleanup will strip the empty line.
;;
;; `auto-cleanup' means cleanup bogus whitespace when the buffer is written.
;; It handles read-only buffers gracefully.
;; It is not included because `whitespace-cleanup' ignores syntax.
;; Meaningful trailing whitespace would be stripped, for example:
;; 1. The space in the "-- " signature in `message-mode'.
;; 2. The trailing spaces in Org verse/example blocks.
;; 3. The trailing spaces in multiline string literals in `prog-mode'.
;;
;; `report-on-bogus' is not included neither.
;; It pops up a report window when composing an email ("-- "), or
;; a Git commit (leading empty line).
(setq whitespace-action nil)

(provide 'init-whitespace-mode)
;;; init-whitespace-mode.el ends here
