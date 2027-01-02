;;; my-org.el --- my-org.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(eval-when-compile (require 'my-holidays))
(require 'cal-iso)
(require 'calendar)
(require 'cl-lib)
(require 'holidays)
(require 'org)
(require 'org-agenda)
(require 'org-element)
(require 'org-lint)

(defvar org--diary-sexp-entry-cache)
(declare-function my/calendar-count-business-days "my-calendar")
(declare-function my/calendar-count-days "my-calendar")
(declare-function my/calendar-date< "my-calendar")
(declare-function my/calendar-gregorian-to-org-inactive "my-calendar")

;;;; Another version of `org-agenda-include-diary'.
(defcustom my/org-agenda-include-diary t
  "Another version of `org-agenda-include-diary'.

`my/org-agenda-include-diary' is a replacement of `org-agenda-include-diary'.
Read on to see how it works.

`my/org-agenda-toggle-diary' is a replacement of `org-agenda-toggle-diary'.
Use `advice-add' to override the latter with the former.

`my/org-agenda-respect-diary-toggle' is a macro.
It is intended to be used in your diary sexps.
For example, if you originally write \"%%(org-calendar-holiday)\",
you should now write
\"%%(my/org-agenda-respect-diary-toggle (org-calendar-holiday))\".

The private cache of `org-diary-sexp-entry' must be disabled for
this variable to take effect.
Use `advice-add' to place `my/org-diary-sexp-entry--no-cache'
as a :before advice for `org-diary-sexp-entry'.

With all of these in place, you can now run `org-agenda-toggle-diary'
to toggle the inclusion of diary sexps in the agenda view."
  :group 'org-agenda-daily/weekly
  :type 'boolean)

;;;###autoload
(defun my/org-agenda-toggle-diary ()
  "Like `org-agenda-toggle-diary'.

See `my/org-agenda-include-diary'."
  (interactive)
  (org-agenda-check-type t 'agenda)
  (setq my/org-agenda-include-diary (not my/org-agenda-include-diary))
  (org-agenda-redo)
  (message "Diary inclusion turned %s"
           (if my/org-agenda-include-diary "on" "off")))

;;;###autoload
(defmacro my/org-agenda-respect-diary-toggle (&rest forms)
  "Evaluate FORMS when `my/org-agenda-include-diary' is non-nil.

See `my/org-agenda-include-diary'."
  `(when my/org-agenda-include-diary
     ,@forms))

;;;; Disable the cache used in `org-diary-sexp-entry'.

;;;###autoload
(defun my/org-diary-sexp-entry--no-cache (&rest _args)
  "Empty the private cache `org--diary-sexp-entry-cache'.

See `my/org-agenda-include-diary'."
  (clrhash org--diary-sexp-entry-cache))

;;;; Cache for `org-calendar-holiday'.

(defvar my/org-calendar-holiday--cache-key nil
  "(`org-starting-day' . `org-agenda-current-span').")

(defvar my/org-calendar-holiday--cache nil
  "Map from an absolute day number to a list of holiday strings.")

(defun my/org-calendar-holiday--build (start-abs end-abs-exclusive)
  "Fill `my/org-calendar-holiday--cache'.

START-ABS and END-ABS-EXCLUSIVE may span more than 12 months."
  (unless my/org-calendar-holiday--cache
    (setq my/org-calendar-holiday--cache (make-hash-table :test #'eql)))
  (clrhash my/org-calendar-holiday--cache)
  (let* ((start (calendar-gregorian-from-absolute start-abs))
         (end-inclusive (calendar-gregorian-from-absolute (1- end-abs-exclusive)))
         (start-year (calendar-extract-year start))
         (end-year (calendar-extract-year end-inclusive))
         (year-count (1+ (- end-year start-year))))
    (dotimes (idx year-count)
      (let* ((holidays (my/holiday-bind (calendar-holiday-list) :year (+ start-year idx))))
        (dolist (holiday holidays)
          (let* ((date (nth 0 holiday))
                 (date-abs (calendar-absolute-from-gregorian date))
                 (description (nth 1 holiday)))
            (puthash date-abs (append
                               (gethash date-abs my/org-calendar-holiday--cache)
                               (list description))
                     my/org-calendar-holiday--cache)))))))

;;;###autoload
(defun my/org-calendar-holiday--around (orig-fun &rest args)
  "Serve `org-calendar-holiday' from a cache while `org-agenda-list' builds.
Call ORIG-FUN with ARGS when the agenda range is not available."
  (if-let* ((_ (buffer-live-p org-agenda-buffer))
            (_ (not (eq org-agenda-buffer (current-buffer))))
            (_ (local-variable-p 'org-starting-day org-agenda-buffer))
            (_ (local-variable-p 'org-agenda-current-span org-agenda-buffer))
            (start-abs (buffer-local-value 'org-starting-day org-agenda-buffer))
            (span (buffer-local-value 'org-agenda-current-span org-agenda-buffer))
            (cache-key (cons start-abs span))
            (ndays (org-agenda-span-to-ndays span start-abs))
            (end-abs-exclusive (+ start-abs ndays))
            (org-agenda-current-date-abs (calendar-absolute-from-gregorian org-agenda-current-date)))
      (progn
        (unless (equal cache-key my/org-calendar-holiday--cache-key)
          (setq my/org-calendar-holiday--cache-key nil)
          (my/org-calendar-holiday--build start-abs end-abs-exclusive)
          (setq my/org-calendar-holiday--cache-key cache-key))
        (unless (<= start-abs org-agenda-current-date-abs end-abs-exclusive)
          (error "Variable org-agenda-current-date %S is outside the agenda range [ %S %S )"
                 org-agenda-current-date
                 (calendar-gregorian-from-absolute start-abs)
                 (calendar-gregorian-from-absolute end-abs-exclusive)))
        (let* ((holiday-strings (gethash org-agenda-current-date-abs my/org-calendar-holiday--cache)))
          (when holiday-strings
            (mapconcat #'identity holiday-strings "; "))))
    (apply orig-fun args)))

;;;###autoload
(defun my/org-calendar-holiday--invalidate (&rest _args)
  "Invalidate the cache."
  (setq my/org-calendar-holiday--cache-key nil))

;;;; Optimization for `org-agenda-list'.

;;;###autoload
(defun my/org-agenda-optimize--around (orig-fun &rest args)
  "Memoize `abbreviate-file-name' and bind `file-name-coding-system'.

On my macOS, `file-name-coding-system' is utf-8-hfs-unix.
With this coding system, it will perform unicode normalization.
See https://github.com/emacs-mirror/emacs/blob/emacs-31.1/lisp/international/ucs-normalize.el
Binding `file-name-coding-system' to utf-8-unix skips the normalization.

`abbreviate-file-name' will be called many times to
construct the tip tool of agenda line.

Call ORIG-FUN with ARGS."
  (let* ((file-name-coding-system 'utf-8-unix)
         (cache (make-hash-table :test #'equal))
         (abbreviate (symbol-function 'abbreviate-file-name)))
    (cl-letf (((symbol-function 'abbreviate-file-name)
               (lambda (filename)
                 (or (gethash filename cache)
                     (puthash filename (funcall abbreviate filename) cache)))))
      (apply orig-fun args))))

;;;; A better version of `org-agenda-columns'.
;;;###autoload
(defun my/org-agenda-columns ()
  "Turn off the time grid and diary sexps, and then turn on column view.

This effectively hides the lines that do not contribute to the column view.
So the column view renders much better."
  (interactive)
  (when (and (org-agenda-check-type nil 'agenda)
             (or org-agenda-use-time-grid my/org-agenda-include-diary))
    (setq org-agenda-use-time-grid nil)
    (setq my/org-agenda-include-diary nil)
    (org-agenda-redo)
    (org-agenda-set-mode-name))
  (org-agenda-columns))

;;;; Custom function for `org-agenda-prefix-format'.

;;;###autoload
(defun my/org-agenda-prefix-format-sorting-key-of-timestamp-up/down ()
  "Return the sorting key of timestamp-up or timestamp-down.

Return an empty string or an ISO 8601 date string."
  (or (when-let* ((timestamp-string (or (org-entry-get (point) "SCHEDULED")
                                        (org-entry-get (point) "DEADLINE")
                                        (org-entry-get (point) "TIMESTAMP")
                                        (org-entry-get (point) "TIMESTAMP_IA")))
                  (abs-date-number (ignore-errors (org-time-string-to-absolute timestamp-string))))
        (format-time-string "%F" (org-time-from-absolute abs-date-number)))
      ""))

;;;; Custom `org-agenda-format-date'
;;;###autoload
(defun my/org-agenda-format-date (date)
  "Format DATE for `org-agenda-format-date'."
  (let* ((year (calendar-extract-year date))
         (month (calendar-extract-month date))
         (day-of-month (calendar-extract-day date))
         (iso-date (calendar-iso-from-absolute (calendar-absolute-from-gregorian date)))
         (week-number (calendar-extract-month iso-date))
         (day-of-year (calendar-day-number date))
         (abbrev-day-name (aref calendar-day-abbrev-array (calendar-extract-day iso-date)))
         (days-in-year (if (calendar-leap-year-p year) 366 365))
         (elapsed-percent (* 100 (/ (float day-of-year) (float days-in-year)))))
    (format "%04d-%02d-%02d %3s W%02d %3d/%3d %3.0f%%"
            year month day-of-month
            abbrev-day-name
            week-number
            day-of-year days-in-year
            elapsed-percent)))

;;;; Additional checkers for `org-lint'.

;; FIXME: org-lint does not check timestamp-syntax in planning.
(defun my/org-lint-planning-timestamp-syntax (ast)
  "Report malformed SCHEDULED, DEADLINE and CLOSED timestamps.
AST is the buffer parse tree.

Basically this fills the gap in `org-lint-timestamp-syntax',
which does not look into planning nodes."
  (apply #'append
         (org-element-map ast 'planning
           (lambda (planning)
             (seq-keep
              (lambda (property)
                (when-let* ((timestamp (org-element-property property planning))
                            (beg (org-element-begin timestamp))
                            (end (org-element-end timestamp))
                            (actual (string-trim (buffer-substring-no-properties beg end)))
                            (expected (string-trim (org-element-interpret-data timestamp)))
                            (_ (not (equal expected actual))))
                  (list beg
                        (format
                         "Potentially malformed %s timestamp %s.  Parsed as: %s"
                         (upcase (substring (symbol-name property) 1))
                         actual
                         expected))))
              '(:closed :deadline :scheduled))))))

(defconst my/org-lint--uppercase-names
  '("CAPTION" "COLUMNS" "RESULTS" "TBLFM")
  "Names of #+NAME syntax that Org commands write in uppercase.

`org-clocktable-write-default' writes #+CAPTION,
`org-columns-store-format' writes #+COLUMNS,
`org-babel--insert-results-keyword' writes #+RESULTS and
`org-table-store-formulas' writes #+TBLFM.")

(defun my/org-lint--expected-name (name element-type)
  "Return NAME in the one case that Org commands write it.
ELEMENT-TYPE is the type of the element owning the line.
`org-create-dblock' writes #+BEGIN: and #+END: of dynamic blocks in
uppercase.
Everything else is lowercase."
  (if (or (member (upcase name) my/org-lint--uppercase-names)
          (eq element-type 'dynamic-block))
      (upcase name)
    (downcase name)))

(defun my/org-lint--check-case-helper (pos what &optional element-type)
  "Report the #+NAME at POS unless NAME is in the case Org writes it.

NAME is the text after #+ up to whitespace, :, or [.
WHAT describes the syntax in the message, e.g. Keyword.
ELEMENT-TYPE is the type of the element owning the line."
  (save-excursion
    (goto-char pos)
    (when (looking-at (rx (* (any " \t")) "#+" (group-n 1 (+ (not (any space ":["))))))
      (let* ((actual (match-string-no-properties 1))
             (expected (my/org-lint--expected-name actual element-type)))
        (unless (string= actual expected)
          (list pos (format "%s #+%s should be written as #+%s"
                            what actual expected)))))))

(defun my/org-lint--beginning-of-last-non-blank-line (element)
  "Return the beginning of the last non-blank line of ELEMENT."
  (save-excursion
    (goto-char (org-element-end element))
    (skip-chars-backward " \t\n")
    (pos-bol)))

(defun my/org-lint-keyword-case (ast)
  "Report keywords not written in the case Org writes them.

AST is the buffer parse tree."
  (org-element-map ast 'keyword
    (lambda (keyword)
      (my/org-lint--check-case-helper (org-element-post-affiliated keyword) "Keyword"))))

(defun my/org-lint-babel-call-case (ast)
  "Report #+call lines not written in the case Org writes them.

AST is the buffer parse tree."
  (org-element-map ast 'babel-call
    (lambda (call)
      (my/org-lint--check-case-helper (org-element-post-affiliated call) "Babel call"))))

(defun my/org-lint-block-case (ast)
  "Report block delimiters not written in the case Org writes them.

AST is the buffer parse tree."
  (delq nil (apply #'append
                   (org-element-map ast '(center-block
                                          comment-block
                                          dynamic-block
                                          example-block
                                          export-block
                                          quote-block
                                          special-block
                                          src-block
                                          verse-block)
                     (lambda (block)
                       (list (my/org-lint--check-case-helper
                              (org-element-post-affiliated block)
                              "Block delimiter"
                              (org-element-type block))
                             (my/org-lint--check-case-helper
                              (my/org-lint--beginning-of-last-non-blank-line block)
                              "Block delimiter"
                              (org-element-type block))))))))

(defun my/org-lint-affiliated-keyword-case (ast)
  "Report affiliated keywords not written in the case Org writes them.

AST is the buffer parse tree."
  (apply #'append
         (org-element-map ast org-element-all-elements
           (lambda (element)
             (let ((post-affiliated (org-element-post-affiliated element))
                   reports)
               (save-excursion
                 (goto-char (org-element-begin element))
                 (while (and post-affiliated (< (point) post-affiliated))
                   (when-let* ((report (my/org-lint--check-case-helper (point) "Affiliated keyword")))
                     (push report reports))
                   (forward-line 1)))
               (nreverse reports))))))

(defun my/org-lint-tblfm-case (ast)
  "Report #+TBLFM lines not written in the case Org writes them.

AST is the buffer parse tree."
  (apply #'append
         (org-element-map ast 'table
           (lambda (table)
             ;; Only Org tables support #+TBLFM.
             (when (eq (org-element-property :type table) 'org)
               (let ((last-line (my/org-lint--beginning-of-last-non-blank-line table))
                     reports)
                 (save-excursion
                   ;; #+TBLFM appears after all rows of the table.
                   (goto-char (org-element-contents-end table))
                   (while (<= (point) last-line)
                     (when-let* ((report (my/org-lint--check-case-helper (point) "Table formula")))
                       (push report reports))
                     (forward-line 1)))
                 (nreverse reports)))))))

(defun my/org-lint-todo-keyword-logging (ast)
  "Report TODO keywords that do not record a timestamp on entry.

Every keyword in #+TODO, #+SEQ_TODO and #+TYP_TODO must have `!' or `@'
before any `/', so that Org always writes a state-change entry.

AST is the buffer parse tree."
  (org-element-map ast 'keyword
    (lambda (keyword)
      (when (member (org-element-property :key keyword)
                    '("TODO" "SEQ_TODO" "TYP_TODO"))
        (let* ((todo-keywords (remove "|" (split-string (org-element-property :value keyword))))
               (invalid-todo-keywords (seq-remove
                                       (lambda (todo-keyword)
                                         ;; `org-extract-log-state-settings' returns nil when `todo-keyword'
                                         ;; contains no log state settings, like "TODO" or "TODO(t)".
                                         ;;
                                         ;; A list of 3-element is returned when `todo-keyword'
                                         ;; contains some log state settings, like "TODO(!)" or "TODO(/!)".
                                         ;; The first element is the todo keyword itself.
                                         ;; The second element is the log state settings when the state is entered.
                                         ;; The third element is the log state settings when the state is left.
                                         ;;
                                         ;; When the second element is non-nil, it must be either `time' or `note'.
                                         ;; So checking its existence is enough.
                                         (nth 1 (org-extract-log-state-settings todo-keyword)))
                                       todo-keywords)))
          (when invalid-todo-keywords
            (list (org-element-post-affiliated keyword)
                  (format "TODO keywords without `!' or `@' on entry: %s"
                          (string-join invalid-todo-keywords " ")))))))))

(org-lint-add-checker 'planning-timestamp-syntax
  "Report malformed timestamps in planning lines."
  #'my/org-lint-planning-timestamp-syntax
  :categories '(timestamp) :trust 'low)

(org-lint-add-checker 'keyword-case
  "Report keywords not written in the case Org writes them."
  #'my/org-lint-keyword-case
  :trust 'low)

(org-lint-add-checker 'affiliated-keyword-case
  "Report affiliated keywords not written in the case Org writes them."
  #'my/org-lint-affiliated-keyword-case
  :trust 'low)

(org-lint-add-checker 'babel-call-case
  "Report babel calls not written in the case Org writes them."
  #'my/org-lint-babel-call-case
  :trust 'low)

(org-lint-add-checker 'tblfm-case
  "Report table formulas not written in the case Org writes them."
  #'my/org-lint-tblfm-case
  :trust 'low)

(org-lint-add-checker 'block-case
  "Report block delimiters not written in the case Org writes them."
  #'my/org-lint-block-case
  :trust 'low)

(org-lint-add-checker 'todo-keyword-logging
  "Report TODO keywords that do not record a timestamp on entry."
  #'my/org-lint-todo-keyword-logging
  :trust 'high)

;;;; Formatters for Org buffers.

;;;###autoload
(defun my/org-fmt-headline-blank-lines ()
  "Normalize the blank lines before every headline in the current buffer.

This function works according to the rules below.
Each headline follows the first rule that applies to it.

A contentless headline is a headline without planning,
properties drawer, or text content.
It may have sub-headlines.

An empty headline is a contentless headline without sub-headlines.

N is the absolute value of `org-cycle-separator-lines'.
If `org-cycle-separator-lines' is 0, then N is taken to be 1.

Here are the rules:
1. A headline at the beginning of the buffer has no blank lines.
2. A headline that is the first child of a contentless headline
   has no blank lines.
3. A headline directly below an empty headline has no blank lines.
4. Headlines with less than N blank lines originally have 1 blank line.
5. Headlines with at least N blank lines originally have N blank lines.

The rationale of the rules:
1. Rule 1 should be obvious.
2. A datetree contains many headlines with only sub-headlines.
   Removing the blank lines between such a headline and its first
   sub-headline gives a compact view with `org-cycle'.
3. An empty headline cannot be folded with TAB,
   so blank lines have to be removed to make it compact.
4. Rule 4 separates a headline from the preceding element with 1 blank
   line.
5. Rule 5 collapses too many blank lines into N."
  (interactive)
  (let ((n (max (abs org-cycle-separator-lines) 1))
        (headlines (nreverse (org-element-map
                                 (org-element-parse-buffer 'headline)
                                 'headline
                               #'identity))))
    ;; Edit in reverse order so that the positions are valid as
    ;; we make changes to the buffer.
    (while headlines
      (let* ((headline (pop headlines))
             ;; The list is in reverse order,
             ;; so the next item in the list is actually the preceding
             ;; headline in the buffer.
             (previous-headline (car headlines))
             (beg-headline (org-element-begin headline))
             (parent (org-element-parent headline))
             (first-child-of-contentless-parent
              (and (org-element-type-p parent 'headline)
                   (eql (org-element-contents-begin parent) beg-headline)))
             (follows-empty-headline
              (and previous-headline
                   (null (org-element-contents-begin previous-headline))))
             (beg-preceding-blank-lines (save-excursion
                                          (goto-char beg-headline)
                                          (skip-chars-backward " \t\n")
                                          (if (bobp) (point) (pos-bol 2))))
             (number-of-blank-lines (count-lines beg-preceding-blank-lines beg-headline)))
        (delete-region beg-preceding-blank-lines beg-headline)
        (goto-char beg-preceding-blank-lines)
        (cond
         ;; Rule 1.
         ((bobp)
          nil)
         ;; Rule 2.
         (first-child-of-contentless-parent
          nil)
         ;; Rule 3.
         (follows-empty-headline
          nil)
         ;; Rule 4.
         ((< number-of-blank-lines n)
          (insert "\n"))
         ;; Rule 5.
         (t
          (insert (make-string n ?\n))))))))

;;;###autoload
(defun my/org-fmt-whitespace ()
  "Remove trailing whitespace, and blank lines at both ends of the buffer.

Meaningful whitespace like that in src blocks is left intact.
When narrowing is in effect, only trailing whitespace is removed."
  (interactive)
  (save-excursion
    ;; When the buffer is not narrowed, remove blank lines at both ends.
    (unless (buffer-narrowed-p)
      (goto-char (point-min))
      (skip-chars-forward " \t\n")
      ;; Keep the indentation of the first non-blank line.
      (delete-region (point-min) (line-beginning-position))

      (goto-char (point-max))
      (skip-chars-backward " \t\n")
      (delete-region (point) (point-max))
      ;; Ensure the end of buffer newline if the buffer is not empty.
      (unless (bobp)
        (insert "\n")))

    (let* ((elements (org-element-parse-buffer 'element))
           (ranges (org-element-map
                       elements
                       '(src-block
                         example-block
                         export-block
                         verse-block
                         comment-block
                         fixed-width)
                     (lambda (element)
                       (if (org-element-type-p element 'fixed-width)
                           ;; fixed-width is something like
                           ;;
                           ;; : line1
                           ;; : line2
                           ;;
                           ;; The beginning position is :post-affiliated.
                           ;; The end position is the end of line after
                           ;; skipping trailing whitespace.
                           (cons (org-element-post-affiliated element)
                                 (save-excursion
                                   (goto-char (org-element-end element))
                                   (skip-chars-backward " \t\n")
                                   (line-end-position)))
                         ;; Block is something like
                         ;;
                         ;; #+begin_block some string
                         ;; content
                         ;; #+end_block
                         ;;
                         ;; The beginning position is after the begin_block line.
                         ;; The end position is before the end_block line.
                         (cons (save-excursion
                                 ;; Point is at |#+begin_block
                                 (goto-char (org-element-post-affiliated element))
                                 ;; Move 1 line forward.
                                 (forward-line 1)
                                 ;; Point is at |content
                                 (goto-char (line-beginning-position)))
                               (save-excursion
                                 ;; Point is after the #+end_block line and its post-blank lines.
                                 (goto-char (org-element-end element))
                                 ;; Point is at #+end_block|
                                 (skip-chars-backward " \t\n")
                                 ;; Point is at |#+end_block
                                 (goto-char (line-beginning-position))))))))
           ;; The end position to the call of `delete-trailing-whitespace'.
           (end (point-max)))
      (dolist (range (nreverse ranges))
        (delete-trailing-whitespace (cdr range) end)
        (setq end (car range)))
      (delete-trailing-whitespace (point-min) end))))

;;;; Information on the date of the Org timestamp at point.

;;;###autoload
(defun my/org-timestamp-date-at-point ()
  "Return the date of the Org timestamp at point as a Gregorian date.

This function works in any buffer.
Return nil if there is no Org timestamp at point, or the date is invalid."
  (when (org-at-timestamp-p 'lax)
    (let ((date (list (string-to-number (match-string-no-properties 3))
                      (string-to-number (match-string-no-properties 4))
                      (string-to-number (match-string-no-properties 2)))))
      (when (calendar-date-is-valid-p date)
        date))))

;;;###autoload
(defun my/org-timestamp-date-bounds-of ()
  "Return the bounds of the Org timestamp at point, or nil."
  (when (my/org-timestamp-date-at-point)
    (cons (match-beginning 0) (match-end 0))))

(put 'my/org-timestamp-date 'thing-at-point #'my/org-timestamp-date-at-point)
(put 'my/org-timestamp-date 'bounds-of-thing-at-point #'my/org-timestamp-date-bounds-of)

(defun my/org--timestamp-date-string ()
  "Return the useful information on the date of the Org timestamp at point.

Return a string, or nil."
  (when-let* ((date (thing-at-point 'my/org-timestamp-date nil))
              (today (calendar-current-date))
              (date-str (my/calendar-gregorian-to-org-inactive date))
              (today-str (my/calendar-gregorian-to-org-inactive today))
              (days (my/calendar-count-days date today))
              (business-days (my/calendar-count-business-days date today)))
    (pcase-let* ((`(,beg-str
                    ,beg-label
                    ,beg-face
                    ,end-str
                    ,end-label
                    ,end-face)
                  (if (my/calendar-date< date today)
                      (list date-str "Point" 'dired-marked today-str "Today" 'calendar-today)
                    (list today-str "Today" 'calendar-today date-str "Point" 'dired-marked))))
      (format "%-16s  %-16s
%s--%s has %d days (inclusive)
%s--%s has %d business days (inclusive)"
              beg-label
              end-label
              (propertize beg-str 'face beg-face)
              (propertize end-str 'face end-face)
              days
              (propertize beg-str 'face beg-face)
              (propertize end-str 'face end-face)
              business-days))))

;;;###autoload
(defun my/org-timestamp-date-print ()
  "Print the return value of `my/org--timestamp-date-string'.

Always return nil."
  (interactive)
  (when-let* ((s (my/org--timestamp-date-string)))
    (message "%s" s))
  nil)

;;;###autoload
(defun my/org-timestamp-date-eldoc-function (&rest _args)
  "Intended to be added to `eldoc-documentation-functions'.

See `my/org--timestamp-date-string'."
  (my/org--timestamp-date-string))

;;;; Footer
(provide 'my-org)
;;; my-org.el ends here
