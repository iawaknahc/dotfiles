;;; init-display-buffer.el --- init-display-buffer.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defvar magit-commit-show-diff)
(defvar org-agenda-window-setup)

;;; Set the base action
;; The intention is to avoid splitting windows.
;; Sometimes it is unavoidable because packages have hard-coded '(inhibit-same-window . t).
;; In that case, we use `display-buffer-pop-up-window' and `display-buffer-below-selected'.
(setq display-buffer-base-action
      `((;; Reuse a window already showing the buffer.
         display-buffer-reuse-window
         ;; Reuse a window whose major mode is the same as that of the buffer about to being displayed.
         display-buffer-reuse-mode-window
         ;; Reuse the selected window
         display-buffer-same-window
         ;; Reuse a window which is not dedicated.
         display-buffer-use-some-window
         ;; Make a new window with `split-window-preferred-function'.
         display-buffer-pop-up-window
         ;; As a last resort, split a window below the selected.
         display-buffer-below-selected)
        ;; in the selected frame
        . ((reusable-frames . the-selected-frame)
           ;; Allow reusing the selected window
           (inhibit-same-window . nil)
           ;; Use the most recently used window
           (some-window . mru))))

;; Prefer a vertical split by default.
(setq split-window-preferred-direction 'vertical)
;; The window height on MacBook is about 50.
;; So 40 means permitting 2 windows stacked.
(setq split-height-threshold 40)
;; The window width on MacBook is about 180.
;; So 100 means permitting 2 windows side by side.
(setq split-width-threshold 100)

;;; Fix Magit commit flow
;; By default, `magit-commit-show-diff' is non-nil.
;; When commit, Magit first shows the commit buffer, followed by the diff buffer.
;; But `magit-commit-diff-inhibit-same-window' is nil by default, thus,
;; The diff buffer will hide the commit buffer, making the commit flow looks broken.
;; When we are committing, we expect the UI to be ready to accept commit message,
;; not viewing the diff.
;; On the other hand, we have enable the flag --verbose by default in git config.
;; The diff is already included in the commit buffer.
(setq magit-commit-show-diff nil)

;;; *Org Agenda*
;; I used to set `org-agenda-window-setup' to other-tab,
;; but that would always create new tabs in the following case:
;; 1. Hit c in the agenda to open calendar
;; 2. Hit c in calendar to open agenda. This will create a new tab.
;; 3. Hit c in the agenda to open calendar
;; 4. Hit c in calendar to open agenda. This will create yet another tab.
;;
;; The default value is reorganize-frame, which shows at most 2 windows.
;; Setting to current-window will cause Org to use `pop-to-buffer-same-window'.
;; See https://github.com/emacs-mirror/emacs/blob/emacs-31.1/lisp/org/org-agenda.el#L3928
;;
;; Before displaying *Org Agenda*, *Agenda Commands* is displayed.
;; That buffer is hard-coded to be displayed with `org-display-buffer-split'.
;; See https://github.com/emacs-mirror/emacs/blob/emacs-31.1/lisp/org/org-agenda.el#L3132
;; And `org-display-buffer-split' uses `display-buffer-in-direction' internally.
;; See https://github.com/emacs-mirror/emacs/blob/emacs-31.1/lisp/org/org-macs.el#L1846
(setq org-agenda-window-setup 'current-window)

;; When an entry is shown by `org-agenda-show-and-scroll-up',
;; `org-agenda-goto', or `org-agenda-follow-mode', open at most one window.
;; `org-agenda-switch-to' still replaces the Org Agenda buffer
;; in the selected window.
;;
;; It is because Org uses `display-buffer-pop-up-window',
;; which in turn uses `split-window-preferred-function',
;; which is `split-window-sensibly'.
;; `split-window-sensibly' reads `split-width-threshold' and `split-height-threshold'.
;; With the current settings, at most 4 windows on MacBook can exist in a frame.
;; With `org-agenda-follow-mode' on, browsing the entries could
;; keep opening new windows.
;; That is annoying.
(defun my/display-buffer-from-org-agenda-p (buffer-or-name action)
  "Return non-nil if an Org Agenda buffer displays an Org buffer in another window.

BUFFER-OR-NAME is an Org buffer popped up from an agenda window.
That is, the selected window shows an `org-agenda-mode' buffer and ACTION
includes `display-buffer-pop-up-window'.
This is a `buffer-match-p' predicate function."
  (and (memq #'display-buffer-pop-up-window (ensure-list (car action)))
       (with-current-buffer (window-buffer) (derived-mode-p 'org-agenda-mode))
       (with-current-buffer buffer-or-name (derived-mode-p 'org-mode))))

(add-to-list 'display-buffer-alist
             `(,#'my/display-buffer-from-org-agenda-p
               . ((display-buffer-reuse-window
                   display-buffer-use-some-window
                   display-buffer-pop-up-window)
                  . ((inhibit-same-window . t)
                     (some-window . mru)))))

;;; Restore the intended user experience of *Calendar*
;; Show *Calendar* in a split window above the selected window.
;;
;; Displaying *Calendar* in a new window works around this bug:
;; 1. Visit a Dired buffer.
;; 2. Run some command that calls `org-read-date'.
;;    Assume `org-read-date-popup-calendar' is non-nil.
;; 3. Suppose *Calendar* is displayed in the window where
;;    the Dired buffer is in.
;; 4. Type in the date and *Calendar* is buried.
;; 5. Type q to quit the Dired buffer.
;; 6. See *Calendar* be popped to.
;;    This is unwanted because we never display
;;    *Calendar* explicitly ourselves.
(add-to-list 'display-buffer-alist
             '((derived-mode . calendar-mode)
               . ((display-buffer-reuse-window
                   display-buffer-in-direction)
                  . ((direction . above)
                     (window . selected)))))

(defun my/display-buffer-from-calendar-p (buffer-or-name &rest _args)
  "Return non-nil if BUFFER-OR-NAME is displayed from a calendar window.

That is, the selected window shows a `calendar-mode' buffer other than
BUFFER-OR-NAME.
This is a `buffer-match-p' predicate function."
  (let ((selected (window-buffer)))
    (and (with-current-buffer selected (derived-mode-p 'calendar-mode))
         (not (eq (get-buffer buffer-or-name) selected)))))

;; Do not replace *Calendar* with buffers displayed from it,
;; such as:
;; 1. `org-calendar-goto-agenda' (bound to "c").
(add-to-list 'display-buffer-alist
             `(,#'my/display-buffer-from-calendar-p
               . ((display-buffer-reuse-window
                   display-buffer-use-some-window)
                  . ((inhibit-same-window . t)))))

;;; Buffers that I prefer displaying in the bottom side window.
(add-to-list
 'display-buffer-alist
 `((or (derived-mode . compilation-mode)
       (derived-mode . occur-mode)
       (derived-mode . flymake-diagnostics-buffer-mode)
       (derived-mode . flymake-project-diagnostics-mode)
       (derived-mode . xref--xref-buffer-mode)
       (derived-mode . xref-edit-mode)
       (derived-mode . debugger-mode)
       (derived-mode . apropos-mode)
       ;; The *Warnings* is in special-mode, so just match by name.
       ,(rx string-start "*Warnings*" string-end)
       ;; The Eldoc buffer is in special-mode.
       ;; The buffer name keeps changing, thus we only match the prefix.
       ,(rx string-start "*eldoc")
       ;; The buffer created by `org-agenda-convert-date'.
       ,(rx string-start "*Dates*" string-end)
       ;; Helper buffers of `calendar'.
       ;; The names are constants defined in calendar.el.
       ,(rx string-start "*Holidays*" string-end)             ; `holiday-buffer'
       ,(rx string-start "*Phases of Moon*" string-end)       ; `lunar-phases-buffer'
       ,(rx string-start "*Sunrise/Sunset Times*" string-end) ; `solar-sunrises-buffer'
       ,(rx string-start "*Other Calendars*" string-end)      ; `calendar-other-calendars-buffer'
       ,(rx string-start "*Yahrzeits*" string-end)            ; `calendar-hebrew-yahrzeit-buffer'
       ,(rx string-start "*Fancy Diary Entries*" string-end)) ; `diary-fancy-buffer'
   ;; display in a side window
   . ((display-buffer-in-side-window) .
      ;; at the bottom
      ((side . bottom)
       ;; spanning 1/3 of the frame height.
       (window-height . 0.33)))))

;;; Buffers that I prefer displaying in the right side window.
;; Here is a concrete example of I know for sure where an *info* buffer should go.
;; Docstrings include reference to various Info manuals.
;; When I follow the reference,
;; I expect the manual to be displayed in the same window.
;; We cannot use `display-buffer-same-window' because
;; the *Help* buffer is displayed in a dedicated side window.
(defun my/display-buffer-alist-from-help-to-info-match (buffer-or-name &rest _args)
  "Return non-nil if BUFFER-OR-NAME is an *info* buffer shown from a *Help* buffer.
This is a `buffer-match-p' predicate function."
  (when-let* ((selected-buf (window-buffer))
              (_ (string= "*Help*" (buffer-name selected-buf)))
              (_ (with-current-buffer buffer-or-name (derived-mode-p 'Info-mode))))
    t))

;; Here is another concrete example of where an *info* buffer should go.
;; When I am in some project, and I need to look up the manual.
;; I want display the manual in a side window, rather than taking up the whole frame.
(defun my/display-buffer-alist-from-project-file-to-info-match (buffer-or-name &rest _args)
  "Return non-nil if BUFFER-OR-NAME is an *info* buffer shown from a project file.
This is a `buffer-match-p' predicate function."
  (when-let* ((selected-buf (window-buffer))
              (current-proj (with-current-buffer selected-buf (project-current)))
              (_ (with-current-buffer buffer-or-name (derived-mode-p 'Info-mode))))
    t))

(add-to-list
 'display-buffer-alist
 ;; There are many buffers in `help-mode', or a mode derived from it.
 ;; For example,
 ;; 1. The buffers created by `with-output-to-temp-buffer'.
 ;; 2. The buffer "*Faces*" created by `list-faces-display'.
 ;; 3. The buffer "*Colors*" created by `list-colors-display'.
 ;; So we match the *Help* buffer by name.
 `((or ,(rx string-start "*Help*" string-end)
       ,(function my/display-buffer-alist-from-help-to-info-match)
       ,(function my/display-buffer-alist-from-project-file-to-info-match)) .
       ;; display in a side window
       ((display-buffer-in-side-window) .
        ;; on the right
        ((side . right)
         ;; spanning 80 columns.
         (window-width . 80)))))

;;; Maximizing windows
(defun my/maximize-window (&optional window)
  "Like `maximize-window', but ignore is set to `safe'.
If WINDOW is nil, it is selected window."
  (interactive)
  (setq window (window-normalize-window window))
  (let* ((horizontal nil)
         (vertical t)
         (ignore 'safe)
         (trail nil)
         (no-up nil)
         (no-down nil)
         (horizontal-max-delta (window-max-delta window horizontal ignore trail no-up no-down window-resize-pixelwise))
         (vertical-max-delta (window-max-delta window vertical ignore trail no-up no-down window-resize-pixelwise)))
    (window-resize window horizontal-max-delta horizontal ignore window-resize-pixelwise)
    (window-resize window vertical-max-delta vertical ignore window-resize-pixelwise)))
;; It is expected to use \\[C-c <left>] and \\[C-c <right>] to restore.
;; The above key bindings are the defaults of `winner-mode' and `tab-bar-history-mode'.
(keymap-global-set "C-x w m" #'my/maximize-window)

(provide 'init-display-buffer)
;;; init-display-buffer.el ends here
