;;; my-calendar.el --- my-calendar.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'cl-lib)
(require 'calendar)
(require 'holidays)

(defcustom my/calendar-business-day-holidays nil
  "A variable that works like `holiday-other-holidays'.
It is used for calculating business days."
  :type 'sexp
  :group 'my/calendar)

;;;###autoload
(defun my/calendar-date-string (date)
  "Return a string intended to be used in `calendar-mode-line-format' for DATE."
  (let* ((year (calendar-extract-year date))
         (month (calendar-extract-month date))
         (day-of-month (calendar-extract-day date))
         (iso-date (calendar-iso-from-absolute (calendar-absolute-from-gregorian date)))
         (week-number (calendar-extract-month iso-date))
         (day-of-year (calendar-day-number date))
         (abbrev-day-name (aref calendar-day-abbrev-array (calendar-extract-day iso-date)))
         (days-in-year (if (calendar-leap-year-p year) 366 365))
         (elapsed-percent (* 100 (/ (float day-of-year) (float days-in-year)))))
    ;; It is observed that the string will be formatted again,
    ;; so the percent sign has to be quoted twice.
    (format "(%04d-%02d-%02d %3s W%02d %3d/%3d %3.0f%%%%)"
            year month day-of-month
            abbrev-day-name
            week-number
            day-of-year days-in-year
            elapsed-percent)))

;;;###autoload
(defun my/calendar-gregorian-from-decode-time (date)
  "Convert `decode-time' DATE to Gregorian date.

Day, month, and year are extracted from DATE directly without any processing."
  (let* ((day (nth 3 date))
         (month (nth 4 date))
         (year (nth 5 date)))
    (list month day year)))

;;;###autoload
(defun my/calendar-gregorian-to-decode-time (date)
  "Convert Gregorian date DATE to `decode-time'.

The return value is in UTC and no DTS is in effect."
  (list
   0 0 0
   (calendar-extract-day date) (calendar-extract-month date) (calendar-extract-year date)
   (calendar-day-of-week date) nil t))

;;;###autoload
(defun my/calendar-gregorian-to-org-string (date)
  "Format Gregorian date DATE to a Org timestamp string."
  (format-time-string "%Y-%m-%d %a" (encode-time (my/calendar-gregorian-to-decode-time date)) t))

;;;###autoload
(defun my/calendar-gregorian-to-org-active (date)
  "Format Gregorian date DATE to a inactive Org timestamp string."
  (format-time-string "<%Y-%m-%d %a>" (encode-time (my/calendar-gregorian-to-decode-time date)) t))

;;;###autoload
(defun my/calendar-gregorian-to-org-inactive (date)
  "Format Gregorian date DATE to a inactive Org timestamp string."
  (format-time-string "[%Y-%m-%d %a]" (encode-time (my/calendar-gregorian-to-decode-time date)) t))

;;;###autoload
(defun my/calendar-gregorian-iso8601-date-string (date)
  "Format Gregorian date DATE to a ISO8601 date string."
  (format-time-string "%Y-%m-%d" (encode-time (my/calendar-gregorian-to-decode-time date)) t))

;;;###autoload
(defun my/calendar-gregorian-iso8601-week-string (date)
  "Format Gregorian date DATE to a ISO8601 week string."
  (format-time-string "%G-W%V" (encode-time (my/calendar-gregorian-to-decode-time date)) t))

;;;###autoload
(defun my/calendar-date< (date1 date2)
  "Return non-nil if DATE1 < DATE2."
  (< (calendar-absolute-from-gregorian date1) (calendar-absolute-from-gregorian date2)))

;;;###autoload
(defun my/calendar-date>= (date1 date2)
  "Return non-nil if DATE1 >= DATE2."
  (>= (calendar-absolute-from-gregorian date1) (calendar-absolute-from-gregorian date2)))

;;;###autoload
(defun my/calendar-date> (date1 date2)
  "Return non-nil if DATE1 > DATE2."
  (> (calendar-absolute-from-gregorian date1) (calendar-absolute-from-gregorian date2)))

;;;###autoload
(defun my/calendar-date-within (beg end date)
  "Return non-nil if DATE >= BEG and DATE <= END."
  (cond
   ((calendar-date-equal date beg) t)
   ((calendar-date-equal date end) t)
   ((and (my/calendar-date< date end) (my/calendar-date< beg date)) t)
   (t nil)))

;;;###autoload
(defun my/calendar-business-day-holidays (beg end)
  "Return a list of holidays between Gregorian date BEG and END.

The holidays are defined in variable `my/calendar-business-day-holidays'."
  (defvar displayed-month)
  (defvar displayed-year)
  (defvar calendar-total-months)
  (let* ((beg-year (calendar-extract-year beg))
         (end-year (calendar-extract-year end))
         (holidays-in-years (cl-loop
                             for year from beg-year to end-year
                             append (let* ((calendar-total-months 12)
                                           (displayed-month 2)
                                           (displayed-year year))
                                      (cl-loop
                                       for exp in my/calendar-business-day-holidays
                                       append (eval exp t)))))
         (holidays (cl-loop
                    for holiday in holidays-in-years
                    for holiday-date = (car holiday)
                    if (my/calendar-date-within beg end holiday-date)
                    collect holiday)))
    (sort holidays :key #'car :lessp #'my/calendar-date<)))

;;;###autoload
(defun my/calendar-count-business-days (a b)
  "Return the number of business days between Gregorian date A and B inclusively."
  (let* ((a-abs (calendar-absolute-from-gregorian a))
         (b-abs (calendar-absolute-from-gregorian b))
         beg
         end
         beg-abs
         end-abs
         (holidays-count 0)
         days)
    (if (< (- b-abs a-abs) 0)
        (progn
          (setq beg b)
          (setq end a)
          (setq beg-abs b-abs)
          (setq end-abs a-abs))
      (setq beg a)
      (setq end b)
      (setq beg-abs a-abs)
      (setq end-abs b-abs))
    (let (last-seen-holiday)
      (pcase-dolist (`(,holiday ,_) (my/calendar-business-day-holidays beg end))
        (when (or (null last-seen-holiday) (not (calendar-date-equal last-seen-holiday holiday)))
          (setq holidays-count (1+ holidays-count))
          (setq last-seen-holiday holiday))))
    (setq days (1+ (- end-abs beg-abs)))
    (setq days (- days holidays-count))
    days))

(defun my/calendar--count-business-days-region ()
  "Return the number of business days between mark and point.

Return nil if there is no mark.

Holidays are defined by variable `my/calendar-business-day-holidays'."
  (when-let* ((mark (car calendar-mark-ring))
              (cursor (calendar-cursor-to-date)))
    (my/calendar-count-business-days mark cursor)))

;;;###autoload
(defun my/calendar-count-days (a b)
  "Return the number of days between Gregorian date A and B inclusively."
  (let* ((a-abs (calendar-absolute-from-gregorian a))
         (b-abs (calendar-absolute-from-gregorian b)))
    (1+ (abs (- b-abs a-abs)))))

(defun my/calendar--count-days-region ()
  "Return the number of days between mark and point.

Return nil if there is no mark."
  (when-let* ((mark (car calendar-mark-ring))
              (cursor (calendar-cursor-to-date)))
    (my/calendar-count-days mark cursor)))

;;;###autoload
(defun my/calendar-count-days-region ()
  "Print the number of days and business days between mark and point."
  (interactive)
  (when-let* ((beg (car calendar-mark-ring))
              (end (calendar-cursor-to-date))
              (beg-is-mark t)
              (days (my/calendar--count-days-region))
              (business-days (my/calendar--count-business-days-region)))
    (when (my/calendar-date< end beg)
      (cl-rotatef beg end)
      (setq beg-is-mark nil))
    (let* ((beg-str (my/calendar-gregorian-to-org-inactive beg))
           (end-str (my/calendar-gregorian-to-org-inactive end)))
      (if beg-is-mark
          (setq beg-str (propertize beg-str 'face 'dired-marked))
        (setq end-str (propertize end-str 'face 'dired-marked)))
      (message "%s--%s has %d days (inclusive)
%s--%s has %d business days (inclusive)"
               beg-str
               end-str
               days
               beg-str
               end-str
               business-days))))

;;;###autoload
(cl-defun my/calendar-gregorian-add (date &key (years 0) (months 0) (weeks 0) (days 0))
  "Add YEARS, MONTHS, WEEKS, DAYS, in that order, to Gregorian date DATE.

YEARS, MONTHS, WEEKS, and DAYS must be integers.
They can be negative, positive or zero."
  (let* ((year (calendar-extract-year date))
         (month (calendar-extract-month date))
         (day (calendar-extract-day date)))

    ;; Handle :years and :months
    (setq months (+ months (* 12 years)))
    (setq month (+ (1- month) months))
    (setq year (+ year (floor month 12)))
    (setq month (1+ (mod month 12)))
    ;; Clamp day to ensure date is valid.
    (setq day (min (calendar-last-day-of-month month year) day))
    (setq date (list month day year))

    ;; Handle :weeks and :days
    (setq days (+ days (* 7 weeks)))
    (calendar-gregorian-from-absolute (+ days (calendar-absolute-from-gregorian date)))))

;;;###autoload
(defun my/calendar-gregorian-from-absolute--before (date)
  "`calendar-gregorian-from-absolute' is documented not supporting dates in BC.

This function checks if DATE is in BC,
in other words, DATE is less than or equal to 0.
Raise an error if so."
  (when (<= date 0)
    (error "Dates in BC are not supported by calendar-gregorian-from-absolute")))

;;;###autoload
(advice-add #'calendar-gregorian-from-absolute :before #'my/calendar-gregorian-from-absolute--before)

;;;###autoload
(defun my/calendar-anniversary (date year)
  "Compute the order of the anniversary of DATE in YEAR.

DATE is a Gregorian date, its year component can be nil.
YEAR is a Gregorian year.

If DATE is 29 February and YEAR is not a leap year,
then 28 February is taken to be the anniversary date.

Return a plist.
:order is the order, or nil if the year component of DATE is nil.
:date is DATE.
:anniversary is a Gregorian matching :order."
  (let* ((month (calendar-extract-month date))
         (day (calendar-extract-day date))
         (day (if (and (eql day 29) (eql month 2) (not (calendar-leap-year-p year)))
                  28
                day))
         (maybe-year (calendar-extract-year date))
         (order (and maybe-year (- year maybe-year)))
         (anniversary (list month day year)))
    (list
     :order order
     :date date
     :anniversary anniversary)))

(provide 'my-calendar)
;;; my-calendar.el ends here
