;;; init-whitespace-mode.el --- init-whitespace-mode.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defvar whitespace-action)
(defvar whitespace-active-style)
(defvar whitespace-display-mappings)
(defvar whitespace-line-column)
(defvar whitespace-mode)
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

;; I used to use whitespace-mode to visualize whitespace.
;; But its mechanism is based on display-table, all whitespace in the buffer is visualized.
;; That is too noisy.
;; To counter the noise, I hacked the face to make the foreground the same as normal background.
;; But this hack fails when the background is not normal background, for example, in Ediff and git-commit buffer.
;;
;; Instead, we have command `my/whitespace-toggle-mark' to toggle visualization of whitespace.
(setq whitespace-style
      '(
        ;; According to the documentation, this symbol must be present for the rest to take effect.
        face

        ;; Highlight trailing whitespace with face `whitespace-trailing'.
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

;; Most of the time we do not need to see the whitespace.
;; When we do, we can use this command.
(defun my/whitespace-toggle-visualization ()
  "Toggle the visualization of whitespace in current buffer."
  (interactive)
  (unless whitespace-mode
    (user-error "Whitespace mode is not turned on in this buffer"))
  (let* ((symbols '(space-mark spaces tab-mark tabs newline-mark newline))
         (whitespace-style (if (memq 'space-mark whitespace-active-style)
                               (seq-difference whitespace-active-style symbols)
                             (seq-union whitespace-active-style symbols))))
    (whitespace-mode -1)
    (whitespace-mode 1)))

(setq whitespace-display-mappings
      '((space-mark   ?\s     [?.])
        (space-mark   ?\u00A0 [?+])
        (tab-mark     ?\t     [?| ?\t])
        (newline-mark ?\n     [?$ ?\n])))

(keymap-global-set "C-c w" #'my/whitespace-toggle-visualization)

(provide 'init-whitespace-mode)
;;; init-whitespace-mode.el ends here
