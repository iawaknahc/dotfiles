;;; my-org-indexing.el --- Index and search Org headlines with org-indexing.py -*- lexical-binding: t; -*-
;;; Commentary:

;; Index the headlines of the Org files in `org-agenda-files' with
;; org-indexing.py, and search them in an Org agenda view.

;;; Code:

(require 'org-element)
(require 'seq)

(defvar org-agenda-archives-mode)
(defvar org-agenda-keep-modes)
(defvar org-agenda-multi)
(defvar org-agenda-overriding-arguments)
(defvar org-agenda-overriding-header)
(defvar org-agenda-redo-command)
(defvar org-agenda-show-inherited-tags)
(defvar org-agenda-skip-archived-trees)
(defvar org-agenda-skip-comment-trees)
(defvar org-agenda-start-with-archives-mode)
(defvar org-agenda-use-tag-inheritance)
(defvar org-cmd)
(defvar org-directory)
(defvar org-effort-property)
(declare-function org-agenda-entry-get-agenda-timestamp "org-agenda")
(declare-function org-agenda-finalize "org-agenda")
(declare-function org-agenda-finalize-entries "org-agenda")
(declare-function org-agenda-fit-window-to-buffer "org-agenda")
(declare-function org-agenda-format-item "org-agenda")
(declare-function org-agenda-mark-header-line "org-agenda")
(declare-function org-agenda-new-marker "org-agenda")
(declare-function org-agenda-prepare "org-agenda")
(declare-function org-agenda-redo "org-agenda")
(declare-function org-agenda-use-sticky-p "org-agenda")
(declare-function org-compile-prefix-format "org-agenda")
(declare-function org-duration-to-minutes "org-duration")
(declare-function org-get-agenda-file-buffer "org-agenda")
(declare-function org-set-sorting-strategy "org-agenda")

;;;; Indexing data of a headline.

(defun my/org-indexing--timestamp-start-to-iso8601-date (timestamp)
  "Format the start part of TIMESTAMP to 2006-01-02.

TIMESTAMP must either be nil, or a Org Element timestamp."
  (when timestamp
    (format "%04d-%02d-%02d"
            (org-element-property :year-start timestamp)
            (org-element-property :month-start timestamp)
            (org-element-property :day-start timestamp))))

(defun my/org-indexing--headline-contents (headline)
  "Return the contents of HEADLINE.

It does not include planning, properties drawers, or sub-headlines."
  (let ((beg (org-element-contents-begin headline)))
    (if (not beg)
        ""
      (org-with-point-at beg
        (let ((section (org-element-at-point)))
          (while (and section (not (org-element-type-p section 'section)))
            (setq section (org-element-parent section)))
          (if (not section)
              ""
            (let ((end (org-element-end section)))
              (goto-char (org-element-begin headline))
              ;; Skip planning and properties drawers only.
              (org-end-of-meta-data)
              (buffer-substring-no-properties (point) end))))))))

(defun my/org-indexing--sri-sha256 (string)
  "Return the SRI sha256 hash of STRING, encoded as UTF-8."
  (concat
   "sha256-"
   (base64-encode-string
    (secure-hash 'sha256 (encode-coding-string string 'utf-8) nil nil t)
    t)))

(defun my/org-indexing--buffer-sri-sha256 ()
  "Return the SRI sha256 hash of the whole current buffer, ignoring narrowing."
  (org-with-wide-buffer
   (my/org-indexing--sri-sha256
    (buffer-substring-no-properties (point-min) (point-max)))))

(defun my/org-indexing-headline (headline &optional filepath filepath-hash)
  "Return a plist for HEADLINE for indexing.

If FILEPATH is nil, then the filename of the current buffer is assumed.
If FILEPATH-HASH is nil, then it is computed from the whole buffer.
Pass it when indexing many headlines of the same buffer,
so that the buffer is hashed only once.

HEADLINE must be a Org Element of headline.
HEADLINE must originate from the current buffer,
otherwise, the hash calculation would be incorrect.

The plist contains necessary information
for an external indexer to work.
Unless otherwise specified, the value are strings.
The ISO8601 date representation is 2006-01-02.

The following information are included:
- :filepath The value of FILEPATH, or nil.
- :filepath_hash The SRI hash of the whole buffer, or FILEPATH-HASH.
- :begin The :begin of HEADLINE, an integer.
- :headline_hash The SRI hash of the headline, including its sub-headlines.
- :title The text in the headline.
  It does not contain stars, TODO keyword, priority, COMMENT and tags.
  That said, it may contain statistics cookies.
- :level The number of stars of the headline, an integer.
- :todo The TODO keyword of the headline,
  nil if the headline has no TODO keyword.
- :todo_type Either TODO, DONE, or nil.
- :priority An uppercase letter from A to Z, or nil.
- :effective_tags A list of effective tags on the headline.
  There is no colons in each tag.
  `org-archive-tag' is not excluded.
- :category The category of the headline.
- :is_archived t if the headline or an ancestor has `org-archive-tag',
  or the file has it in its file tags, or nil.
  Like :is_commented, HEADLINE must have its parents.
- :is_commented t if the headline or an ancestor has a comment keyword,
  or nil.  HEADLINE must have its parents for the ancestors to count,
  as an element from `org-element-parse-buffer' has.
- :is_footnote t if the headline is a footnote section, or nil.
- :scheduled_date_start The ISO8601 date representation of the start part of
  SCHEDULED, or nil.
- :deadline_date_start The ISO8601 date representation of the start part of
  DEADLINE, or nil.
- :closed_date_start The ISO8601 date representation of the start part of
  CLOSED, or nil.
- :first_active-date-start The ISO8601 date representation of the start part of
  the first active timestamp in the headline, or nil.
- :contents The contents of the headline.
  Sub-headlines are of course not included."
  (unless filepath
    (when (buffer-file-name)
      (setq filepath (expand-file-name (buffer-file-name)))))
  (unless filepath-hash
    (setq filepath-hash (my/org-indexing--buffer-sri-sha256)))
  (save-excursion
    (goto-char (org-element-begin headline))
    (let* ((headline-hash (my/org-indexing--sri-sha256
                           (buffer-substring-no-properties
                            (org-element-begin headline)
                            (org-element-end headline))))
           (title (org-element-property :raw-value headline))
           (level (org-element-property :true-level headline))
           (todo (org-element-property :todo-keyword headline))
           (todo-type-symbol (org-element-property :todo-type headline))
           (todo-type (if todo-type-symbol
                          (upcase (symbol-name todo-type-symbol))
                        nil))
           (priority-char (org-element-property :priority headline))
           (priority (if priority-char
                         (char-to-string priority-char)
                       nil))
           ;; Like `org-in-commented-heading-p', which the agenda uses to skip
           ;; commented trees: the headline or an ancestor is commented.
           (is-commented (and (org-element-property-inherited
                               :commentedp headline 'with-self)
                              t))
           (is-footnote (and (org-element-property :footnote-section-p headline) t))
           (scheduled-date-start (my/org-indexing--timestamp-start-to-iso8601-date
                                  (org-element-property :scheduled headline)))
           (deadline-date-start (my/org-indexing--timestamp-start-to-iso8601-date
                                 (org-element-property :deadline headline)))
           (closed-date-start (my/org-indexing--timestamp-start-to-iso8601-date
                               (org-element-property :closed headline)))
           (properties-alist (org-entry-properties nil 'all))
           (effective-tags (seq-map #'substring-no-properties (org-get-tags nil nil)))
           ;; Like `org-agenda-skip', which skips archived trees: the headline
           ;; or an ancestor is archived (`org-in-archived-heading-p'),
           ;; or the file is tagged with `org-archive-tag'.
           ;; This does not depend on the settings of tag inheritance.
           (is-archived (and (or (org-element-property-inherited
                                  :archivedp headline 'with-self)
                                 (member org-archive-tag org-file-tags))
                             t))
           (category (alist-get "CATEGORY" properties-alist nil nil #'equal))
           (first-active-date-start (my/org-indexing--timestamp-start-to-iso8601-date
                                     (org-timestamp-from-string
                                      (alist-get "TIMESTAMP" properties-alist nil nil #'equal))))
           (contents (my/org-indexing--headline-contents headline)))
      (list
       :filepath filepath
       :filepath_hash filepath-hash
       :begin (org-element-begin headline)
       :headline_hash headline-hash
       :title title
       :level level
       :todo todo
       :todo_type todo-type
       :priority priority
       :effective_tags effective-tags
       :category category
       :is_archived is-archived
       :is_commented is-commented
       :is_footnote is-footnote
       :scheduled_date_start scheduled-date-start
       :deadline_date_start deadline-date-start
       :closed_date_start closed-date-start
       :first_active_date_start first-active-date-start
       :contents contents))))

;;;; Indexing the agenda files.

(defconst my/org-indexing--file-regexp "\\.org\\(?:_archive\\)?\\'"
  "Regexp matching the names of files to be indexed.")

(defun my/org-indexing--files ()
  "Return the files to index according to variable `org-agenda-files'.

A file entry is collected if its name matches `my/org-indexing--file-regexp'.
A directory entry contributes the regular files directly inside it
whose names match `my/org-indexing--file-regexp'.
`org-agenda-file-regexp' is ignored.
Other entries are ignored.

Each file is returned as its true name, with symbolic links resolved,
and only once, so a symbolic link to another collected file adds nothing."
  (unless (listp org-agenda-files)
    (error "`org-agenda-files' is not a list: %S" org-agenda-files))
  (let (files)
    (dolist (entry org-agenda-files)
      (let ((entry (expand-file-name entry)))
        (cond
         ((file-directory-p entry)
          (dolist (file (directory-files entry t my/org-indexing--file-regexp))
            ;; Skip things like the dangling symlinks of lock files.
            (when (file-regular-p file)
              (push (file-truename file) files))))
         ((and (file-regular-p entry)
               (string-match-p my/org-indexing--file-regexp entry))
          (push (file-truename entry) files)))))
    (delete-dups (nreverse files))))

(defun my/org-indexing--headline-json (headline)
  "Return the JSON of HEADLINE as returned by `my/org-indexing-headline'."
  (let ((plist (copy-sequence headline)))
    (setq plist (plist-put plist :effective_tags
                           (vconcat (plist-get plist :effective_tags))))
    (dolist (key '(:is_archived :is_commented :is_footnote))
      (setq plist (plist-put plist key (if (plist-get plist key) t :false))))
    (json-serialize plist :null-object nil)))

(defun my/org-indexing--send-file (process filepath)
  "Send the indexing data of every headline in FILEPATH to PROCESS as NDJSON.
The file is read from disk, so a buffer visiting it is ignored.
FILEPATH is indexed as given, which should be its true name.
Send nothing if the file no longer exists; whoever deleted it
also causes its records to be deleted."
  ;; Read the attributes before the contents.  If the file changes in between,
  ;; the recorded time is older than the file, so the change is noticed later.
  (when-let* ((attributes (file-attributes filepath)))
    (let ((mtime-ns (car (time-convert (file-attribute-modification-time attributes)
                                       1000000000)))
          (size (file-attribute-size attributes)))
      (with-temp-buffer
        (insert-file-contents filepath)
        ;; Org derives the default category from the file name.
        ;; Reset it before the buffer is killed, so that killing it does not
        ;; ask to save a modified buffer visiting a file.
        (setq buffer-file-name filepath)
        (set-buffer-modified-p nil)
        (unwind-protect
            (let ((create-lockfiles nil)
                  ;; The buffer is fresh, so the cache can only be empty, but
                  ;; parsing from the text keeps the result independent of it.
                  (org-element-use-cache nil))
              ;; Do not run `org-mode-hook' and global modes on this scratch buffer.
              (delay-mode-hooks (org-mode))
              (let ((filepath-hash (my/org-indexing--buffer-sri-sha256)))
                (org-element-map (org-element-parse-buffer 'headline) 'headline
                  (lambda (headline)
                    (let ((plist (my/org-indexing-headline headline filepath filepath-hash)))
                      (setq plist (plist-put plist :filepath_mtime_ns mtime-ns))
                      (setq plist (plist-put plist :filepath_size size))
                      (process-send-string
                       process
                       (concat (my/org-indexing--headline-json plist) "\n")))))))
          (setq buffer-file-name nil))))))

;;;;; The writer queue.

;; Xapian allows one writer at a time, so every command that writes the
;; database goes through this queue, which runs one job at a time.
;; A job is (overwrite) or (update FILEPATH...).

(defvar my/org-indexing--writer-queue nil
  "The jobs waiting to write the database, oldest first.")

(defvar my/org-indexing--writer-busy nil
  "Non-nil while a job is writing the database.")

(defconst my/org-indexing--log-buffer-name "*my/org-indexing*"
  "The buffer that logs the commands run by the writer queue and their output.")

(defun my/org-indexing--writer-enqueue (job)
  "Add JOB to the writer queue, and start it if nothing is running.
An update job is merged into an update job that is already waiting,
so that a burst of changes is handled in one batch."
  (let ((last (car (last my/org-indexing--writer-queue))))
    (if (and (eq (car job) 'update) (eq (car last) 'update))
        (setcdr last (seq-union (cdr last) (cdr job)))
      (setq my/org-indexing--writer-queue
            (append my/org-indexing--writer-queue (list job)))))
  (my/org-indexing--writer-run-next))

(defun my/org-indexing--writer-run-next ()
  "Start the next job of the writer queue, unless a job is running."
  (when (and (not my/org-indexing--writer-busy) my/org-indexing--writer-queue)
    (let ((job (pop my/org-indexing--writer-queue)))
      (setq my/org-indexing--writer-busy t)
      (pcase job
        (`(overwrite) (my/org-indexing--overwrite-job))
        (`(update . ,filepaths) (my/org-indexing--update-job filepaths))
        (_ (my/org-indexing--writer-done)
           (error "Unknown writer job: %S" job))))))

(defun my/org-indexing--writer-done ()
  "Mark the running job as finished, and start the next one."
  (setq my/org-indexing--writer-busy nil)
  (my/org-indexing--writer-run-next))

(defun my/org-indexing--run (args feed then)
  "Run org-indexing.py with ARGS as part of the running job.
FEED is nil, or a function called with the process to write its input.
Its input is closed afterwards.  When the process succeeds, call THEN.
When it fails, or FEED signals an error, log it and finish the job,
so that the queue goes on with the next job."
  ;; Bind `default-directory' so that the buffer and the process
  ;; have a sensible value of `default-directory'.
  (let* ((default-directory (file-name-as-directory (expand-file-name org-directory)))
         (buffer (get-buffer-create my/org-indexing--log-buffer-name))
         (process
          (progn
            (with-current-buffer buffer
              (goto-char (point-max))
              (insert (format-time-string "[%FT%T%z] ")
                      (mapconcat #'shell-quote-argument (cons "org-indexing.py" args) " ")
                      "\n"))
            (make-process
             :name "my/org-indexing"
             :buffer buffer
             :command (cons "org-indexing.py" args)
             :connection-type 'pipe
             :coding 'utf-8-unix
             :noquery t
             :sentinel
             (lambda (process _event)
               (unless (process-live-p process)
                 (if (and (eq (process-status process) 'exit)
                          (zerop (process-exit-status process)))
                     (funcall then)
                   (message "org-indexing.py %s failed, see buffer %s"
                            (car args) my/org-indexing--log-buffer-name)
                   (my/org-indexing--writer-done))))))))
    (condition-case err
        (progn
          (when feed
            (funcall feed process))
          (process-send-eof process))
      (error
       (with-current-buffer buffer
         (goto-char (point-max))
         (insert (format "Error while sending input: %s\n" (error-message-string err))))
       ;; The sentinel reports the failure and finishes the job.
       (delete-process process)))))

(defun my/org-indexing--overwrite-job ()
  "Replace the database with an index of all collected files."
  (let ((filepaths (my/org-indexing--files)))
    (my/org-indexing--run
     ;; Every run indexes all files, so it must replace the existing database.
     (list "index" "--overwrite")
     (lambda (process)
       (let ((i 0))
         (dolist (filepath filepaths)
           (setq i (1+ i))
           (message "Indexing (%d/%d) %s" i (length filepaths) filepath)
           (my/org-indexing--send-file process filepath))))
     (lambda ()
       (message "Indexed %d files" (length filepaths))
       (my/org-indexing--writer-done)))))

(defun my/org-indexing--update-job (filepaths)
  "Bring the index of FILEPATHS up to date with the files on disk.
First delete everything indexed for them, then index those that still
exist and are collected.  This handles changed, added, emptied, deleted
and renamed files alike."
  (my/org-indexing--run
   (append (list "delete" "--") filepaths)
   nil
   (lambda ()
     (let* ((collected (make-hash-table :test #'equal))
            (to-index (progn
                        (dolist (filepath (my/org-indexing--files))
                          (puthash filepath t collected))
                        (seq-filter (lambda (filepath) (gethash filepath collected))
                                    filepaths))))
       (if (null to-index)
           (my/org-indexing--writer-done)
         (my/org-indexing--run
          (list "index")
          (lambda (process)
            (dolist (filepath to-index)
              (my/org-indexing--send-file process filepath)))
          #'my/org-indexing--writer-done))))))

(defun my/org-indexing-update-files (filepaths)
  "Queue an update of the index of FILEPATHS, which are true names.
See `my/org-indexing--update-job'."
  (my/org-indexing--writer-enqueue (cons 'update filepaths)))

;;;###autoload
(defun my/org-indexing-overwrite-database ()
  "Replace the database with an index of the files in `org-agenda-files'.

See `my/org-indexing--files' for how files are collected.
The files are read from disk, and their headlines are streamed as NDJSON
to \"org-indexing.py index --overwrite\".
It runs in the writer queue, after any job that is already running."
  (interactive)
  (my/org-indexing--writer-enqueue (list 'overwrite)))

;;;;; Watching the agenda files with fswatch.

;; An fswatch event only says that a path may have changed.  The update job
;; decides what to do from the file on disk, so event types are not needed.

(defvar my/org-indexing-watch-delay 1.0
  "Seconds to wait after the last file event before updating the index.")

(defvar my/org-indexing--watch-process nil
  "The fswatch process, or nil.")

(defvar my/org-indexing--watch-output ""
  "Output of fswatch that does not end with a NUL yet.")

(defvar my/org-indexing--watch-directories nil
  "Real names of the directories listed in `org-agenda-files', when watching.")

(defvar my/org-indexing--watch-files nil
  "Real names of the files listed in `org-agenda-files', when watching.")

(defvar my/org-indexing--watch-pending (make-hash-table :test #'equal)
  "File paths with events since the last update, as keys.")

(defvar my/org-indexing--watch-timer nil
  "The timer that queues the update of the pending file paths.")

(defvar my/org-indexing--watch-restart-timer nil
  "The timer that restarts fswatch after it died.")

(defun my/org-indexing--watch-targets ()
  "Return (DIRECTORIES . FILES), the true names of what `org-agenda-files' lists.
Entries that do not exist are left out."
  (unless (listp org-agenda-files)
    (error "`org-agenda-files' is not a list: %S" org-agenda-files))
  (let (directories files)
    (dolist (entry org-agenda-files)
      (let ((entry (expand-file-name entry)))
        (cond
         ((file-directory-p entry)
          (push (file-name-as-directory (file-truename entry)) directories))
         ((file-regular-p entry)
          (push (file-truename entry) files)))))
    (cons (delete-dups (nreverse directories)) (delete-dups (nreverse files)))))

(defun my/org-indexing--watch-relevant-p (filepath)
  "Return non-nil if an event for FILEPATH may change what is collected.
FILEPATH is a true name.  It is judged by its name alone, since the file may
no longer exist: a file listed in `org-agenda-files', or a file directly in a
listed directory whose name matches `my/org-indexing--file-regexp' and is not
a lock file."
  (or (member filepath my/org-indexing--watch-files)
      (let ((name (file-name-nondirectory filepath)))
        (and (member (file-name-directory filepath) my/org-indexing--watch-directories)
             (string-match-p my/org-indexing--file-regexp name)
             (not (string-prefix-p ".#" name))))))

(defun my/org-indexing--watch-filter (_process output)
  "Collect the file paths in fswatch OUTPUT, and schedule their update.
Paths are separated by NUL, and OUTPUT may end in the middle of one."
  (let* ((paths (split-string (concat my/org-indexing--watch-output output) "\0"))
         (complete (butlast paths)))
    ;; The last element is the incomplete path after the last NUL, or "".
    (setq my/org-indexing--watch-output (car (last paths)))
    (dolist (path complete)
      (unless (string-empty-p path)
        (let ((filepath (file-truename path)))
          (when (my/org-indexing--watch-relevant-p filepath)
            (puthash filepath t my/org-indexing--watch-pending)))))
    (when (> (hash-table-count my/org-indexing--watch-pending) 0)
      (when my/org-indexing--watch-timer
        (cancel-timer my/org-indexing--watch-timer))
      (setq my/org-indexing--watch-timer
            (run-with-timer my/org-indexing-watch-delay nil
                            #'my/org-indexing--watch-flush)))))

(defun my/org-indexing--watch-flush ()
  "Queue an update of the pending file paths."
  (setq my/org-indexing--watch-timer nil)
  (let ((filepaths (hash-table-keys my/org-indexing--watch-pending)))
    (clrhash my/org-indexing--watch-pending)
    (when filepaths
      (my/org-indexing-update-files filepaths))))

(defun my/org-indexing--watch-sentinel (process event)
  "Restart fswatch after a delay when PROCESS dies with EVENT."
  (unless (process-live-p process)
    (setq my/org-indexing--watch-process nil)
    (message "fswatch exited (%s); restarting it in 2 seconds" (string-trim event))
    (setq my/org-indexing--watch-restart-timer
          (run-with-timer 2 nil #'my/org-indexing--watch-start))))

(defun my/org-indexing--watch-start ()
  "Start watching what `org-agenda-files' lists, unless already watching."
  (setq my/org-indexing--watch-restart-timer nil)
  (unless my/org-indexing--watch-process
    (pcase-let ((`(,directories . ,files) (my/org-indexing--watch-targets)))
      (setq my/org-indexing--watch-directories directories
            my/org-indexing--watch-files files
            my/org-indexing--watch-output "")
      (let ((watched (delete-dups (append directories
                                          (mapcar #'file-name-directory files)))))
        (if (null watched)
            (message "Nothing in `org-agenda-files' to watch")
          (setq my/org-indexing--watch-process
                (make-process
                 :name "my/org-indexing-fswatch"
                 :buffer nil
                 :command (append (list "fswatch"
                                        ;; Separate paths with NUL, which no
                                        ;; path contains.
                                        "-0"
                                        "--event=Created" "--event=Updated"
                                        "--event=Removed" "--event=Renamed"
                                        "--event=MovedFrom" "--event=MovedTo"
                                        "--")
                                  watched)
                 :connection-type 'pipe
                 :coding 'utf-8-unix
                 :noquery t
                 :filter #'my/org-indexing--watch-filter
                 :sentinel #'my/org-indexing--watch-sentinel)))))))

(defun my/org-indexing--watch-stop ()
  "Stop watching, and drop the pending file paths."
  (when my/org-indexing--watch-restart-timer
    (cancel-timer my/org-indexing--watch-restart-timer)
    (setq my/org-indexing--watch-restart-timer nil))
  (when my/org-indexing--watch-timer
    (cancel-timer my/org-indexing--watch-timer)
    (setq my/org-indexing--watch-timer nil))
  (clrhash my/org-indexing--watch-pending)
  (when my/org-indexing--watch-process
    ;; Stopping on purpose must not trigger the restart.
    (set-process-sentinel my/org-indexing--watch-process #'ignore)
    (delete-process my/org-indexing--watch-process)
    (setq my/org-indexing--watch-process nil)))

;;;;; Catching up with changes made while not watching.

(defun my/org-indexing--file-records ()
  "Return the records of the indexed files, a hash table from file path.
Each value is a plist with :filepath_mtime_ns, :filepath_size and
:filepath_hash, as printed by \"org-indexing.py files\".
Reading does not need the writer queue, since Xapian allows readers
alongside the writer."
  (let ((records (make-hash-table :test #'equal))
        (stderr (make-temp-file "my-org-indexing-files")))
    (unwind-protect
        (with-temp-buffer
          (let* ((coding-system-for-read 'utf-8-unix)
                 (status (call-process "org-indexing.py" nil (list t stderr) nil "files")))
            (unless (eql status 0)
              (error "Command org-indexing.py files failed (%s): %s" status
                     (string-trim (with-temp-buffer
                                    (insert-file-contents stderr)
                                    (buffer-string))))))
          (goto-char (point-min))
          (while (progn (skip-chars-forward " \t\n") (not (eobp)))
            (let ((record (json-parse-buffer :object-type 'plist)))
              (puthash (plist-get record :filepath) record records))))
      (delete-file stderr))
    records))

(defun my/org-indexing--file-changed-p (filepath record)
  "Return non-nil if FILEPATH differs from its RECORD, a plist or nil.
A file is unchanged if its modification time and size are as recorded,
which is decided without reading it.  Otherwise its contents are hashed
the same way as when indexing, and compared with the recorded hash."
  (let ((attributes (file-attributes filepath)))
    (cond
     ((null record) t)
     ((null attributes) t)
     ((and (equal (plist-get record :filepath_mtime_ns)
                  (car (time-convert (file-attribute-modification-time attributes)
                                     1000000000)))
           (equal (plist-get record :filepath_size)
                  (file-attribute-size attributes)))
      nil)
     (t
      (not (equal (plist-get record :filepath_hash)
                  (with-temp-buffer
                    (insert-file-contents filepath)
                    (my/org-indexing--buffer-sri-sha256))))))))

(defun my/org-indexing--catch-up ()
  "Queue an update of the files that changed since they were indexed.
Compare the collected files with the records of the indexed files:
new and changed files, and recorded files that are gone or no longer
collected, are updated in one batch.  See `my/org-indexing--file-changed-p'."
  (let ((records (my/org-indexing--file-records))
        (collected (my/org-indexing--files))
        (new 0) (changed 0) (removed 0) (unchanged 0)
        filepaths)
    (dolist (filepath collected)
      (let ((record (gethash filepath records)))
        (cond
         ((null record)
          (push filepath filepaths)
          (setq new (1+ new)))
         ((my/org-indexing--file-changed-p filepath record)
          (push filepath filepaths)
          (setq changed (1+ changed)))
         (t
          (setq unchanged (1+ unchanged))))
        (remhash filepath records)))
    ;; What is left is recorded but no longer collected.
    (maphash (lambda (filepath _record)
               (push filepath filepaths)
               (setq removed (1+ removed)))
             records)
    (message "Index catch-up: %d new, %d changed, %d removed, %d unchanged"
             new changed removed unchanged)
    (when filepaths
      (my/org-indexing-update-files (nreverse filepaths)))))

;;;;; Keeping the index up to date.

;;;###autoload
(define-minor-mode my/org-indexing-watch-mode
  "Keep the index up to date with the files in `org-agenda-files'.

When enabled, watch what `org-agenda-files' lists with fswatch, and update
the index of files as they change, are added, or are deleted.  Then catch up
with the changes made while not watching: new and changed files, and indexed
files that are gone, are updated in one batch.

When disabled, stop watching.  Jobs that are already writing or waiting to
write the database still finish.

To watch a changed `org-agenda-files', disable and enable the mode again."
  :global t
  :group 'org
  (if my/org-indexing-watch-mode
      (condition-case err
          (progn
            (dolist (program '("fswatch" "org-indexing.py"))
              (unless (executable-find program)
                (user-error "Cannot find %s in `exec-path'" program)))
            ;; Watch first, so that a change made during the catch-up
            ;; is not missed.  At worst, a file is updated twice.
            (my/org-indexing--watch-start)
            (my/org-indexing--catch-up))
        (error
         (my/org-indexing--watch-stop)
         (setq my/org-indexing-watch-mode nil)
         (signal (car err) (cdr err))))
    (my/org-indexing--watch-stop)))

;;;; Search view backed by org-indexing.

(defvar my/org-indexing-search-limit 1000
  "The maximum number of results of `my/org-indexing-search-view'.")

(defun my/org-indexing--archives ()
  "Return which archives to search, for \"org-indexing.py search --archives\".
Like the built-in agenda views, follow `org-agenda-archives-mode',
which \\<org-agenda-mode-map>\\[org-agenda-archives-mode] toggles.
Archived trees are skipped unless it is non-nil
or `org-agenda-skip-archived-trees' is nil.
Archive files are searched only when it is t.

This is called before `org-agenda-prepare', which resets the mode to
`org-agenda-start-with-archives-mode' for a new agenda, so use the value
it will have: the current one when refreshing, as `org-agenda-redo' sets
`org-agenda-keep-modes', or in a block agenda, whose mode was already
reset before its first block."
  (let ((mode (if (or org-agenda-keep-modes org-agenda-multi)
                  org-agenda-archives-mode
                org-agenda-start-with-archives-mode)))
    (cond
     ((eq mode t) "all")
     ((or mode (not org-agenda-skip-archived-trees)) "trees")
     (t "none"))))

(defun my/org-indexing--commented ()
  "Return whether to search commented trees, for \"--commented\".
Like the built-in agenda views, skip them unless
`org-agenda-skip-comment-trees' is nil."
  (if org-agenda-skip-comment-trees "exclude" "include"))

(defun my/org-indexing--search (query archives commented)
  "Search the index for QUERY, and return the list of results.
ARCHIVES is \"none\", \"trees\" or \"all\", see `my/org-indexing--archives'.
COMMENTED is \"include\" or \"exclude\", see `my/org-indexing--commented'.
Each result is a plist as printed by \"org-indexing.py search\":
:headline is the indexed headline, and :highlights is a list of plists
with :type, :text and :ranges."
  (let ((stderr (make-temp-file "my-org-indexing-search"))
        (coding-system-for-read 'utf-8-unix)
        (coding-system-for-write 'utf-8-unix))
    (unwind-protect
        (with-temp-buffer
          (let ((status (call-process
                         "org-indexing.py" nil (list t stderr) nil
                         "search" "--format" "ndjson"
                         "--limit" (number-to-string my/org-indexing-search-limit)
                         "--archives" archives
                         "--commented" commented
                         ;; End of options: the query may start with -.
                         "--" query)))
            (unless (eql status 0)
              (user-error "Search failed (%s): %s" status
                          (string-trim (with-temp-buffer
                                         (insert-file-contents stderr)
                                         (buffer-string))))))
          (goto-char (point-min))
          (let (results)
            (while (progn (skip-chars-forward " \t\n") (not (eobp)))
              (push (json-parse-buffer :object-type 'plist
                                       :array-type 'list
                                       :null-object nil
                                       :false-object nil)
                    results))
            (nreverse results)))
      (delete-file stderr))))

(defun my/org-indexing--highlight (text ranges)
  "Return a copy of TEXT with the `match' face added to RANGES.
RANGES are (START END) pairs of character positions in TEXT."
  (let ((text (copy-sequence text)))
    (dolist (range ranges)
      (add-face-text-property (nth 0 range) (nth 1 range) 'match nil text))
    text))

(defun my/org-indexing--result-highlight (result type)
  "Return the highlight plist of TYPE in the search RESULT, or nil.
TYPE is \"title\" or \"contents\"."
  (seq-find (lambda (highlight) (equal (plist-get highlight :type) type))
            (plist-get result :highlights)))

(defun my/org-indexing-search-view--highlight-title (entry title ranges)
  "Add the `match' face to RANGES of TITLE where TITLE appears in ENTRY.
RANGES are (START END) pairs of character positions in TITLE.
ENTRY is a string returned by `org-agenda-format-item', which is its prefix
followed by the heading text in its `txt' property.  TITLE is looked up in
that heading text only, so text in the prefix, like the category, is never
highlighted.  Do nothing if the heading text does not contain TITLE, which
happens when Org has changed it, e.g. by moving a time of day to the prefix."
  (when ranges
    (let* ((heading-start (- (length entry)
                             (length (get-text-property 0 'txt entry))))
           (title-start (string-search title entry heading-start)))
      (when title-start
        (dolist (range ranges)
          (add-face-text-property (+ title-start (nth 0 range))
                                  (+ title-start (nth 1 range))
                                  'match nil entry))))))

(defun my/org-indexing-search-view--entry (result)
  "Return the agenda entry string for the search RESULT.
It is built like an entry of `org-search-view', with the properties that
the tags and todo views add for sorting, filtering and limiting:
`todo-state', `ts-date', `priority', `urgency', `effort' and
`effort-minutes'.  The contents excerpt, with its matches highlighted,
is in the text property `my/org-indexing-contents',
for `my/org-indexing-search-view--eldoc'."
  (let* ((headline (plist-get result :headline))
         (filepath (plist-get headline :filepath))
         (title (plist-get headline :title))
         (title-highlight (my/org-indexing--result-highlight result "title"))
         (contents-highlight (my/org-indexing--result-highlight result "contents")))
    (with-current-buffer (org-get-agenda-file-buffer filepath)
      ;; `auto-mode-alist' does not map .org_archive to `org-mode', so an
      ;; archive file without a mode line is visited in another mode.
      ;; The indexer parses it as Org, so do the same.
      (unless (derived-mode-p 'org-mode)
        (org-mode))
      (org-with-wide-buffer
       (goto-char (plist-get headline :begin))
       (unless (org-at-heading-p)
         (error "No headline at %s in %s; the index is out of date"
                (plist-get headline :begin) filepath))
       (let* ((marker (org-agenda-new-marker (point)))
              (category (org-get-category))
              (level (make-string (org-reduced-level (org-outline-level)) ?\s))
              (inherited-tags
               (or (eq org-agenda-show-inherited-tags 'always)
                   (and (listp org-agenda-show-inherited-tags)
                        (memq 'todo org-agenda-show-inherited-tags))
                   (and (eq org-agenda-show-inherited-tags t)
                        (or (eq org-agenda-use-tag-inheritance t)
                            (memq 'todo org-agenda-use-tag-inheritance)))))
              (tags (org-get-tags nil (not inherited-tags)))
              (todo-state (org-get-todo-state))
              (effort (org-entry-get (point) org-effort-property))
              (effort-minutes (and effort (org-duration-to-minutes effort)))
              ;; Like the tags and todo views, the date depends on the
              ;; sorting strategy, which is already selected.
              (ts-date-pair (org-agenda-entry-get-agenda-timestamp (point)))
              (heading (progn
                         (skip-chars-forward "* ")
                         (buffer-substring-no-properties (point) (line-end-position))))
              ;; Like the tags view, the priority is also the urgency.
              (priority (org-get-priority heading))
              (entry (org-agenda-format-item
                      ""
                      ;; For %e in `org-agenda-prefix-format'.
                      (org-add-props heading nil
                        'effort effort
                        'effort-minutes effort-minutes)
                      level category tags t)))
         ;; This sets `face' to nil on the whole entry, so highlight after it.
         (org-add-props entry
             (list 'face nil
                   'done-face 'org-agenda-done
                   'org-not-done-regexp org-not-done-regexp
                   'org-todo-regexp org-todo-regexp
                   'org-complex-heading-regexp org-complex-heading-regexp
                   'mouse-face 'highlight
                   'help-echo "mouse-2 or RET jump to location")
           'org-marker marker
           'org-hd-marker marker
           'level level
           'todo-state todo-state
           'ts-date (car ts-date-pair)
           ;; The date strategies look for the date type in `type'.
           'type (concat "search" (cdr ts-date-pair))
           'priority priority
           'urgency priority
           'effort effort
           'effort-minutes effort-minutes
           'my/org-indexing-contents
           (and contents-highlight
                (my/org-indexing--highlight (plist-get contents-highlight :text)
                                            (plist-get contents-highlight :ranges))))
         (my/org-indexing-search-view--highlight-title
          entry title (plist-get title-highlight :ranges))
         entry)))))

(defun my/org-indexing-search-view--eldoc (&rest _)
  "Return the contents excerpt of the agenda entry at point, for Eldoc.
Return nil on a line without one, such as a header line."
  (org-get-at-bol 'my/org-indexing-contents))

(defun my/org-indexing-search-view--enable-eldoc ()
  "Show contents excerpts with Eldoc in the current agenda buffer."
  ;; Eldoc only shows documentation after the commands it knows,
  ;; and the agenda's own movement commands are not among them.
  (eldoc-add-command 'org-agenda-next-line 'org-agenda-previous-line
                     'org-agenda-next-item 'org-agenda-previous-item
                     'org-agenda-forward-block 'org-agenda-backward-block)
  (add-hook 'eldoc-documentation-functions
            #'my/org-indexing-search-view--eldoc nil t)
  ;; An excerpt can have several lines.  This is local to the agenda buffer,
  ;; and `org-agenda-mode' resets it when the buffer is reused.
  (setq-local eldoc-echo-area-use-multiline-p t)
  (eldoc-mode 1))

(defun my/org-indexing-search-view-edit ()
  "Edit the query of the view at point, and rerun it."
  (interactive)
  (let* ((old (or (nth 1 (get-text-property
                          ;; At the end of the buffer, on the empty last line,
                          ;; there is no character to hold the property, so use
                          ;; the one before, like `org-agenda-redo' does.
                          (if (and (eobp) (not (bobp))) (1- (point)) (point))
                          'org-last-args))
                  (user-error "No query here")))
         (new (read-string "Query: " (string-trim-right old))))
    ;; `org-agenda-overriding-arguments' has the same shape as `org-last-args'.
    (let ((org-agenda-overriding-arguments (list nil new)))
      (org-agenda-redo))))

(defvar-keymap my/org-indexing-search-view-map
  :doc "Keys active on the lines of `my/org-indexing-search-view'."
  "[" #'my/org-indexing-search-view-edit
  "]" #'my/org-indexing-search-view-edit)

(defun my/org-indexing-search-view--header (query results)
  "Return the header of the view of QUERY with RESULTS.
It honors `org-agenda-overriding-header' like the built-in views."
  (let ((default
         (concat
          (propertize "Query:" 'face 'org-agenda-structure) " "
          (propertize query 'face 'org-agenda-structure-filter) "\n"
          ;; Like `org-search-view', show help only outside block agendas.
          (unless org-agenda-multi
            (concat (propertize "Press [ or ] to edit the query string"
                                'face 'org-agenda-structure-secondary)
                    "\n"))
          (when (= (length results) my/org-indexing-search-limit)
            (concat (propertize
                     (format "Showing the first %d results; the results may have been truncated, use a more specific query"
                             my/org-indexing-search-limit)
                     'face 'warning)
                    "\n")))))
    (cond
     ((null org-agenda-overriding-header) default)
     ((equal org-agenda-overriding-header "") "")
     ((stringp org-agenda-overriding-header)
      (concat (propertize org-agenda-overriding-header 'face 'org-agenda-structure)
              "\n"))
     ((functionp org-agenda-overriding-header)
      (funcall org-agenda-overriding-header))
     (t (user-error "Invalid `org-agenda-overriding-header': %S"
                    org-agenda-overriding-header)))))

;;;###autoload
(defun my/org-indexing-search-view (&optional query)
  "Show the headlines matching QUERY, searched with org-indexing.
QUERY uses the syntax of org-indexing.py.  If it is nil or empty, read it.
Use it as an `org-agenda-custom-commands' entry:
\(KEY DESC my/org-indexing-search-view QUERY).

With `org-agenda-sticky', an existing buffer of the view is shown as it is,
without reading a query or searching; use r or g to refresh it."
  ;; `org-agenda-prepare' throws `exit' when a sticky agenda buffer
  ;; can be shown as it is.
  (catch 'exit
    ;; Check this before reading the query and searching.
    ;; `org-agenda-redo' binds `org-agenda-sticky' to nil, so r and g
    ;; do not take this branch.
    (when (org-agenda-use-sticky-p)
      (org-agenda-prepare))
    (let ((new (nth 1 org-agenda-overriding-arguments)))
      (when (stringp new)
        (setq query new)))
    (when (or (null query) (string-empty-p query))
      (setq query (read-string "Query: ")))
    ;; Search first, so that a bad query does not leave a half-built buffer.
    (let ((results (my/org-indexing--search query
                                            (my/org-indexing--archives)
                                            (my/org-indexing--commented))))
      ;; It sets up the buffer for writing agenda lines.
      ;; In a block agenda, it narrows to the block.
      (org-agenda-prepare (concat "QUERY " query))
      ;; Format and sort entries like `org-search-view'.
      (org-compile-prefix-format 'search)
      (org-set-sorting-strategy 'search)
      ;; Tell Org how r and g rerun this view.
      (setq org-agenda-redo-command `(my/org-indexing-search-view ,query))
      (insert (my/org-indexing-search-view--header query results))
      ;; Mark the first line as the start of the block, for navigation
      ;; in a block agenda.
      (org-agenda-mark-header-line (point-min))
      (when results
        (insert (org-agenda-finalize-entries
                 (mapcar #'my/org-indexing-search-view--entry results) 'search)
                "\n"))
      (goto-char (point-min))
      (unless org-agenda-multi
        (org-agenda-fit-window-to-buffer))
      ;; `org-last-args' is what r and g pass back: (PREFIX-ARG QUERY).
      ;; `keymap' makes [ and ] edit the query on the lines of this view only.
      (add-text-properties (point-min) (point-max)
                           `(org-last-args (nil ,query)
                                           keymap ,my/org-indexing-search-view-map
                                           org-redo-cmd ,org-agenda-redo-command
                                           org-series-cmd ,org-cmd))
      (my/org-indexing-search-view--enable-eldoc)
      (org-agenda-finalize)
      (setq buffer-read-only t))))

;;;; Footer
(provide 'my-org-indexing)
;;; my-org-indexing.el ends here
