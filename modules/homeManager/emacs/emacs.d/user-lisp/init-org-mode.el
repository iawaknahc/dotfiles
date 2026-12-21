;;; init-org-mode.el --- init-org-mode.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'cl-lib)

(defvar org-agenda-custom-commands)
(defvar org-agenda-file-regexp)
(defvar org-agenda-files)
(defvar org-agenda-include-diary)
(defvar org-agenda-prefix-format)
(defvar org-agenda-show-all-dates)
(defvar org-agenda-sorting-strategy)
(defvar org-agenda-sticky)
(defvar org-archive-sibling-heading)
(defvar org-attach-id-dir)
(defvar org-capture-templates)
(defvar org-clock-clocked-in-display)
(defvar org-clock-out-switch-to-state)
(defvar org-clock-out-when-done)
(defvar org-clock-persist)
(defvar org-clock-update-period)
(defvar org-default-notes-file)
(defvar org-directory)
(defvar org-format-latex-options)
(defvar org-hide-block-startup)
(defvar org-id-completion-targets)
(defvar org-id-link-to-org-use-id)
(defvar org-id-method)
(defvar org-id-prefix)
(defvar org-id-ts-format)
(defvar org-imenu-depth)
(defvar org-inhibit-logging)
(defvar org-link-descriptive)
(defvar org-log-done)
(defvar org-log-into-drawer)
(defvar org-log-redeadline)
(defvar org-log-refile)
(defvar org-log-repeat)
(defvar org-log-reschedule)
(defvar org-mode-map)
(defvar org-outline-path-complete-in-steps)
(defvar org-preview-latex-default-process)
(defvar org-refile-targets)
(defvar org-refile-use-outline-path)
(defvar org-src-content-indentation)
(defvar org-src-tab-acts-natively)
(defvar org-startup-folded)
(defvar org-timestamp-custom-formats)
(defvar org-timestamp-rounding-minutes)
(defvar org-todo-keywords)
(defvar org-treat-S-cursor-todo-selection-as-state-change)
(defvar org-treat-insert-todo-heading-as-state-change)
(defvar org-use-fast-todo-selection)
(declare-function diary-mark-entries "diary-lib")
(declare-function diary-view-entries "diary-lib")
(declare-function my/org-agenda-optimize--around "my-org")
(declare-function my/org-calendar-holiday--around "my-org")
(declare-function my/org-calendar-holiday--invalidate "my-org")
(declare-function my/org-count-days-at-point "my-org")
(declare-function my/org-indexing-watch-mode "my-org-indexing")
(declare-function org-agenda-redo "org-agenda")
(declare-function org-calendar-holiday "org")
(declare-function org-capture-goto-last-stored "org-capture")
(declare-function org-clock-in "org-clock")
(declare-function org-columns "org-colview")
(declare-function org-datetree-find-date-create "org-datetree")
(declare-function org-element-property "org-element-ast" t t)
(declare-function org-entry-get "org")
(declare-function org-entry-is-done-p "org")
(declare-function org-entry-is-todo-p "org")
(declare-function org-find-olp "org")
(declare-function org-get-heading "org")
(declare-function org-insert-link-global "ol")
(declare-function org-lint "org-lint")
(declare-function org-lint-add-checker "org-lint")
(declare-function org-lint-checker-name "org-lint" t t)
(declare-function org-map-entries "org")
(declare-function org-refile "org-refile")
(declare-function org-sort-entries "org")
(declare-function org-store-link "ol")
(declare-function org-timestamp-from-string "org")
(declare-function org-timestamp-to-time "org")
(declare-function org-today "org")
(declare-function org-todo "org")
(declare-function org-toggle-timestamp-overlays "org")
(declare-function vulpea-db-query "vulpea-db-query")
(declare-function vulpea-note-level "vulpea-note" t t)
(declare-function vulpea-note-path "vulpea-note" t t)
(declare-function vulpea-note-tags "vulpea-note" t t)

;;;; Make sure Org-mode only read and write in ~/org
(setq org-directory "~/org")
(setq org-default-notes-file "~/org/inbox.org")
(setq org-attach-id-dir "~/org/attachments/")


;;;; Source blocks
;; To work around a very annoying bug.
;; 1. It is in org-mode.
;; 2. It is in a src block of emacs-lisp.
;; 3. electric-indent-mode is t.
;; 4. tab-always-indent is t.
;; 5. Type RET
;; 6. Nothing happens.
(setq org-src-tab-acts-natively nil)
;; Change the indentation added by C-c ' to 0.
(setq org-src-content-indentation 0)


;;;; Startup visibility
;; This is equivalent to having =#+startup: content= in every file.
;; This is particularly useful since every file now has a top-level properties drawer
;; containing an ID property.
(setq org-startup-folded 'content)
;; Hide blocks.
(setq org-hide-block-startup t)


;;;; Timestamps
;; Org-mode timestamp format cannot be customized.
;; Attempt to modify `org-timestamp-formats' will cause Org-mode unable to parse the timestamp correctly.
;; Therefore, we work around by using `org-timestamp-custom-formats'.
(setq org-timestamp-custom-formats '("%G-W%V-%u" . "%G-W%V-%u %H:%M"))
;; Increment minute by 5 minutes. This is the default.
(setq org-timestamp-rounding-minutes '(0 5))
(add-hook 'org-ctrl-c-ctrl-c-hook #'my/org-count-days-at-point)

;;;; Links and IDs
;; Do not conceal links.
(setq org-link-descriptive nil)
;; Use `org-id-ts-format' to generate ID.
(setq org-id-method 'ts)
;; When prefix is non-nil,
;; The generated ID is PREFIX : GENERATED
;; That is, a colon is always added between the prefix and the generated part.
;; This is not documented in `org-id-prefix',
;; but documented in the example given in `org-id-new'.
;; I do not like this behavior, so just leave `org-id-prefix' as nil, which is also the default.
(setq org-id-prefix nil)
;; Make `org-store-link' create an ID.
;; This is barely useful because we want to be able to fuzzy search any headlines in any files, and
;; generate an ID in-just-time, and finally insert the link to that ID.
;; The built-in pcomplete "[[*" of Org does not support this.
;; It merely inserts the search-based link in the same file.
(setq org-id-link-to-org-use-id 'create-if-interactive)
;; Instead of using `org-id-prefix' to add prefix,
;; we embed the prefix in `org-id-ts-format'.
;; This format is the format used by Denote.
(setq org-id-ts-format "%Y%m%dT%H%M%S")
;; The default value of `org-id-completion-targets' includes (nil . t) as the car of the list.
;; That will make id completion skip file-level IDs in Org buffers.
;; (nil . t) will also cause `org-insert-link-globally' to fail in non-Org buffers.
;; So it is better to drop it.
(setq org-id-completion-targets '((org-id-files . t)))

;;;; TODO and logging
;; The idea here is to make Org to always write a state-change entry, without asking for a note.
;; To attach a note, simply to go to the state-change entry line and append " \\",
;; and write the note on the continuation line.
;; There is no global option to control whether Org writes state-change entry.
;; Instead, it is controlled by the TODO keyword spec.
;; To ensure every state-change is logged, all TODO keyword spec must contain either "!" or "@".
;;
;; Here is the intended workflow.
;; Use M-S-RET to insert a new TODO.
;; Since `org-treat-insert-todo-heading-as-state-change' is non-nil,
;; it is logged.
;; To switch from TODO to DONE, use S-<right>.
;; It bypasses the fast selection, and logs because
;; `org-treat-S-cursor-todo-selection-as-state-change' is non-nil.
;; To switch to any state, use C-c C-t with fast selection.
;; In particular, to switch from TODO to CANCELED, use C-c C-t c.
;; Using S-<right> twice will log an unwanted intermediate DONE state.

;; Log state-change entry into the drawer :LOGBOOK:.
(setq org-log-into-drawer t)

;; Write CLOSED in the planning when a TODO is DONE.
(setq org-log-done 'time)
;; Having `org-log-done' being `time' alone does not make Org to write a state-change entry.
;; We need to attach `!' to every TODO state.
(setq org-todo-keywords '((sequence "TODO(t!)" "|" "DONE(d!)")
                          (sequence "|" "CANCELED(c@)")))
;; M-S-RET logs a state-change entry.
(setq org-treat-insert-todo-heading-as-state-change t)
;; S-<left> and S-<right> logs a state-change entry.
(setq org-treat-S-cursor-todo-selection-as-state-change t)
;; Use fast selection if any keyword has fast selection key defined.
(setq org-use-fast-todo-selection 'auto)

;; Write the property LAST_REPEAT and a state-change entry.
;; See `org-log-note-headings'.
(setq org-log-repeat 'time)
;; Write a state-change entry when refiling.
;; See `org-log-note-headings'.
(setq org-log-refile 'time)
;; Write a state-change entry when rescheduling.
;; See `org-log-note-headings'.
(setq org-log-reschedule 'time)
;; Write s state-change entry when changing deadline.
;; See `org-log-note-headings'.
(setq org-log-redeadline 'time)

;;;; Clock
;; Only save the running clock.
;; `org-clock-persistence-insinuate' must be called in order to make this effective.
(setq org-clock-persist 'clock)
;; Update the clock mode line string every 20 seconds.
(setq org-clock-update-period 20)
;; Clock out when the task is marked DONE.
;; The default is t.
(setq org-clock-out-when-done t)
;; Do not switch state when clocking out.
;; When a capture template has :clock-in and :clock-resume,
;; the time spent on creating the capture is clocked.
;; When the capture is a TODO item,
;; we want to track the time we spent on creating the capture,
;; but definitely do not want to mark the TODO item as DONE.
(setq org-clock-out-switch-to-state nil)
;; `frame-title-format' may not work as expected when
;; the following conditions hold:
;;
;; 1. It is on macOS NS build.
;; 2. A tiling window manager, like AeroSpace, is in use.
;; 3. `frame-resize-pixelwise' is nil.
;;
;; In that case, the frame title will be set unconditionally in
;; https://github.com/emacs-mirror/emacs/blob/emacs-31.1/src/nsterm.m#L8285
;; when Emacs considers itself resizing.
;;
;; Condition 1 cannot be changed.
;; Condition 2 is unlikely to be changed because I want to use tiling window manager.
;; Thus, we can only change Condition 3.
;; We just need to set `frame-resize-pixelwise' to t.
;;
;; When `frame-resize-pixelwise' set to t,
;; the symptom occurs less often.
;; It will certainly occur when we move the frame with the tiling window manager,
;; for example, moving the frame of Emacs to another AeroSpace workspace with an existing AeroSpace window.
;;
;; The symptom will correct itself when the clock ticks one more minute.
;; This observation implies if the frame title is different, it will be re-displayed.
;; If we really want a workaround, we can customize `org-clock-frame-title-format',
;; and include something that is different per invocation, like a timestamp.
;; I experimented with this and found that the frame-title-format is actually
;; evaluated more often than I thought.
;; So I left out this workaround.
(setq org-clock-clocked-in-display 'both)
;; This function must be called.
;; Otherwise, `org-clock-persist' has no effect.
(org-clock-persistence-insinuate)


;;;; Activation
(keymap-global-set "C-c a" #'org-agenda)
(keymap-global-set "C-c l" #'org-store-link)
(keymap-global-set "C-c c" #'org-capture)
(keymap-global-set "C-c C" #'org-capture-goto-last-stored)
;; C-c C-l is `org-insert-link' in `org-mode-map'.
(keymap-global-set "C-c C-l" #'org-insert-link-global)
;; C-c C-o is `org-open-at-point' in `org-mode-map'.
(keymap-global-set "C-c C-o" #'org-open-at-point-global)
(with-eval-after-load 'org
  ;; The default "C-c C-x C-t" is too long.
  (keymap-set org-mode-map "C-c t" #'org-toggle-timestamp-overlays))


;;;; Agenda
(setq org-agenda-files '("~/org/"))
(setq org-agenda-file-regexp
      (rx (or
           (seq string-start
                ;; Exclude any file that starts with a dot.
                (not ".")
                (* anychar)
                ;; Include any file with the tag project or area.
                "_"
                (or "project" "area")
                (or (seq "_" (* anychar) ".org") ".org")
                string-end)
           (seq string-start
                "beorg.org"
                string-end))))

;; Compatibility with `org-calendar-goto-agenda'.
;; As of Org 9.8.10, `org-calendar-goto-agenda' uses the fixed
;; agenda buffer name "*Org Agenda(a)*".
;; That name is only used when `org-agenda-sticky' is non-nil,
;; and the agenda view is created with "C-c a a".
;;
;; The intended workflow is:
;; 1. Type "C-c a a" to open "*Org Agenda(a)*".
;; 2. Type "c" to open "*Calendar*", and that buffer is now focused.
;; 3. Go to another week, and type "c" to call `org-calendar-goto-agenda'.
;; 4. The original "*Org Agenda(a)*" is refreshed, and is now focused.
;; 5. We can now repeat from Step 2.
;;
;; Apart from this compatibility fix, `org-agenda-sticky' causes
;; Org not to refresh the agenda view unless we ask it to do so.
(setq org-agenda-sticky t)

;; Customize todo, tags, and search such that the entry's date is shown.
(setq
 org-agenda-prefix-format
 '((agenda . " %-12:c%?-12t% s")
   (todo . " %-12:c%(my/org-agenda-prefix-format-date-string)")
   (tags . " %-12:c%(my/org-agenda-prefix-format-date-string)")
   (search . " %-12:c%(my/org-agenda-prefix-format-date-string)")))

;; Customize todo and tags such that the entries are first ordered by timestamp.
(setq
 org-agenda-sorting-strategy
 '((agenda habit-down time-up urgency-down category-keep)
   (todo timestamp-up urgency-down category-keep)
   (tags timestamp-up urgency-down category-keep)
   (search category-keep)))

(setq
 org-agenda-custom-commands
 '(("q" "Query" my/org-indexing-search-view "")
   ("A" "All agenda" my/org-indexing-search-view "has:agenda"
    ((org-agenda-sorting-strategy '(timestamp-up urgency-down category-keep))))))

(setq
 ;; According to the manual
 ;; https://orgmode.org/manual/Weekly_002fdaily-agenda.html#Calendar_002fDiary-integration-1
 ;; it is faster to use `org-calendar-holiday' to show holidays in the agenda view.
 org-agenda-include-diary nil)

;; Speed up `org-calendar-holiday'
(advice-add #'org-calendar-holiday :around #'my/org-calendar-holiday--around)
(advice-add #'org-agenda-redo :before #'my/org-calendar-holiday--invalidate)

(defun my/org-agenda-toggle-show-all-dates ()
  "Toggle the global value of `org-agenda-show-all-dates' and rebuild the agenda."
  (interactive)
  (setq org-agenda-show-all-dates (not org-agenda-show-all-dates))
  (org-agenda-redo)
  (message "Show all dates: %s" (if org-agenda-show-all-dates "on" "off")))

;; Speed up `org-agenda-list'.
(advice-add #'org-agenda-list :around #'my/org-agenda-optimize--around)

;; Speed up `org-diary'.
(advice-add #'org-diary :around #'my/org-agenda-optimize--around)

;; Enable org-indexing
(add-hook 'after-init-hook #'my/org-indexing-watch-mode)


;;;; Column view
(defun my/org-ctrl-c-ctrl-c-column-view ()
  "Turn on column view when we are at the buffer global COLUMNS property line.
When column view is on, \\[org-ctrl-c-ctrl-c] already turns it off.
And in fact, it has a higher priority than us."
  (when (save-excursion
          (beginning-of-line)
          (looking-at-p (rx line-start "#+COLUMNS: ")))
    ;; `org-columns-overlays' is unbound until the first time `org-columns' is called.
    (unless (and (boundp 'org-columns-overlays) org-columns-overlays)
      (org-columns)
      t)))
(add-hook 'org-ctrl-c-ctrl-c-hook #'my/org-ctrl-c-ctrl-c-column-view)


;;;; Capture
(cl-defun my/org-capture-template
    (&rest args &key key description type target template &allow-other-keys)
  "A helper to create a capture template.
ARGS, KEY, DESCRIPTION, TYPE, TARGET, TEMPLATE, PROPERTIES are interpreted
according to the manual."
  (let* ((rest (copy-sequence args)))
    (cl-remf rest :key)
    (cl-remf rest :description)
    (cl-remf rest :type)
    (cl-remf rest :target)
    (cl-remf rest :template)
    `(,key ,description ,type ,target ,template ,@rest)))

(defun my/org-capture-template-set-todo ()
  "Set the headline to TODO.

`org-treat-insert-todo-heading-as-state-change' is respected."
  (let ((org-inhibit-logging (not org-treat-insert-todo-heading-as-state-change)))
    (org-todo "TODO")))

(setq
 org-capture-templates
 (list (my/org-capture-template
        :key "t"
        :description "Create a vulpea-compatible heading-level note and clock the time spent on creating it"
        :type 'entry
        :target '(file "")
        :template "%?
:PROPERTIES:
:ID:      %(org-id-new)
:CREATED: %<[%Y-%m-%d %a %H:%M]>
:END:"
        :hook #'my/org-capture-template-set-todo
        :clock-in t
        :clock-resume t)))

;;;; Refile
(defun my/org-refile-targets-with-vulpea ()
  "Return a list of filepaths suitable for `org-refile-targets'."
  (let* ((file-notes (vulpea-db-query (lambda (note)
                                        (let* ((level (vulpea-note-level note)))
                                          (equal 0 level)))))
         (filepaths (seq-map #'vulpea-note-path file-notes)))
    filepaths))

;; All file-level notes are refile targets.
(setq org-refile-targets '((my/org-refile-targets-with-vulpea . t)))
;; Setting to file means the candidate in the Refile interface looks like
;; "file.org/heading1/heading2/heading3".
;; Having the filename allows me to fuzzy search using Orderless.
(setq org-refile-use-outline-path 'file)
;; Setting this to nil means populate the Refile interface
;; with all target headlines at once.
;; This is useful because we are using Orderless.
;; Typically we type something like "filename partial-heading1 partial-heading2" to locate the target.
(setq org-outline-path-complete-in-steps nil)


;;;; Integrate `org-lint' with `flymake'.
(defun my/flymake-org-lint (report-fn &rest _args)
  "A flymake backend for `org-lint'.
REPORT-FN is respected."
  (let* ((source (current-buffer))
         (reports-alist (org-lint))
         diags)
    (dolist (element reports-alist)
      (pcase-let* ((`(,_id [,line ,_trust ,msg ,checker]) element)
                   (`(,beg . ,end) (flymake-diag-region source (string-to-number line)))
                   (code (symbol-name (org-lint-checker-name checker)))
                   (info (list "org-lint" code msg))
                   (diag (flymake-make-diagnostic source beg end :error info)))
        (push diag diags)))
    (funcall report-fn (nreverse diags))))

(defun my/flymake-org-lint--add-to-flymake-diagnostic-functions ()
  "Add `my/flymake-org-lint' to `flymake-diagnostic-functions'."
  (add-hook 'flymake-diagnostic-functions #'my/flymake-org-lint nil t))
(add-hook 'org-mode-hook #'my/flymake-org-lint--add-to-flymake-diagnostic-functions)

(with-eval-after-load 'org-lint
  ;; Register the checkers defined there.
  (require 'my-org))

;;;; Archive
(defun my/org-event--timestamp ()
  "Return the timestamp object of the event at point, or nil.
SCHEDULED takes precedence over DEADLINE, which takes precedence
over the first active timestamp in the entry."
  (when-let* ((s (or (org-entry-get nil "SCHEDULED")
                     (org-entry-get nil "DEADLINE")
                     (org-entry-get nil "TIMESTAMP"))))
    (org-timestamp-from-string s)))

(defun my/org-event--past-p (timestamp)
  "Return non-nil if TIMESTAMP ended before today.
Repeating and diary timestamps are never considered past."
  (and (memq (org-element-property :type timestamp) '(active active-range))
       (not (org-element-property :repeater-type timestamp))
       (< (time-to-days (org-timestamp-to-time timestamp t)) (org-today))))

;;;###autoload
(defun my/org-archive-past-events ()
  "Refile past top-level events into a datetree.
The datetree is under `org-archive-sibling-heading'.
An event is a top-level headline with a planning or an active timestamp.
The datetree entry is taken from the start of that timestamp."
  (interactive)
  ;; Make `org-archive-sibling-heading' available.
  (require 'org-archive)
  (save-excursion
    (save-restriction
      (widen)
      (let* ((file (buffer-file-name))
             (archive (org-find-olp (list org-archive-sibling-heading) t))
             (events nil))
        ;; Collect first, because refiling moves headlines around.
        (org-map-entries
         (lambda ()
           ;; 1. The entry has a timestamp.
           (when-let* ((timestamp (my/org-event--timestamp))
                       ;; 2. The entry is not a TODO, or it is done.
                       (_ (or (not (org-entry-is-todo-p)) (org-entry-is-done-p)))
                       ;; 3. The entry is not the headline Archive.
                       (_ (/= (point) archive))
                       ;; 4. The timestamp is in the past.
                       (_ (my/org-event--past-p timestamp)))
             (push (cons (point-marker) timestamp) events)))
         "LEVEL=1")
        (pcase-dolist (`(,marker . ,timestamp) (reverse events))
          (let* ((date (list (org-element-property :month-start timestamp)
                             (org-element-property :day-start timestamp)
                             (org-element-property :year-start timestamp)))
                 (target (save-excursion
                           (save-restriction
                             (goto-char archive)
                             (org-datetree-find-date-create date 'subtree-at-point)
                             (point)))))
            (goto-char marker)
            (org-refile nil nil (list org-archive-sibling-heading file nil target))
            (set-marker marker nil)))
        (set-marker archive nil)
        (message "Archived %d past event(s)" (length events))))))

(defun my/org-event--sort-key ()
  "Return the sort key of the top-level headline at point.
`org-archive-sibling-heading' sorts last.  Headlines without a usable
timestamp sort just before it, after all dated events."
  ;; Make `org-archive-sibling-heading' available.
  (require 'org-archive)
  (let* ((timestamp (my/org-event--timestamp)))
    (cond
     ((equal (org-get-heading t t t t) org-archive-sibling-heading)
      most-positive-fixnum)
     ((memq (org-element-property :type timestamp) '(active active-range))
      (float-time (org-timestamp-to-time timestamp)))
     (t
      most-positive-fixnum))))

;;;###autoload
(defun my/org-sort-events ()
  "Sort top-level events by timestamp.
`org-archive-sibling-heading' is kept last."
  (interactive)
  ;; Sort the whole buffer as a region, so that it works regardless of
  ;; where point is and whether the buffer starts with a headline.
  (save-mark-and-excursion
    (save-restriction
      (widen)
      (let* ((transient-mark-mode t))
        (goto-char (point-min))
        (set-mark (point-max))
        (org-sort-entries nil ?f #'my/org-event--sort-key #'<)))))

;;;; Latex
(setq org-preview-latex-default-process 'dvisvgm)
(setq org-format-latex-options (plist-put org-format-latex-options :scale 1.3))

;;;; Babel
(org-babel-do-load-languages
 'org-babel-load-languages
 '((awk . t)
   (shell . t)
   (clojure . t)
   (emacs-lisp . t)
   (fennel . t)
   (sed . t)
   (lua . t)
   (js . t)
   (python . t)
   (ruby . t)))

;;;; Imenu
;; The default is 2, which is too small to be useful.
(setq org-imenu-depth 99)
(defun my/org-imenu--ensure-imenu-create-index-function-is-set ()
  "Make sure `imenu-create-index-function' is `org-imenu-get-tree'.

In org-compat.el, there is a `with-eval-after-load' imenu hook
to add a hook to `org-mode-hook' to set up `imenu-create-index-function'.
However, if a Org file is opened by imenu is loaded,
that hook is never added.

The workaround here is to load imenu in `after-init-hook'."
  (require 'imenu))
(add-hook 'after-init-hook #'my/org-imenu--ensure-imenu-create-index-function-is-set)

(provide 'init-org-mode)
;;; init-org-mode.el ends here
