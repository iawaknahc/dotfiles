;;; init-calendar.el --- init-calendar.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'my-solar)
(require 'my-lunar)
(require 'my-cal-china)
(require 'my-holidays)

(defvar org-directory)

;; ISO calendar starts on Monday.
(setopt calendar-week-start-day 1)

;; Display ISO week number.
(setopt calendar-left-margin (+ 2 (length "W01")))
(setopt calendar-intermonth-spacing (+ 5 (length "W01")))
(setopt calendar-intermonth-text
        '(propertize
          (format "W%.2d"
                  (calendar-extract-month (calendar-iso-from-absolute (calendar-absolute-from-gregorian (list month day year)))))
          'font-lock-face 'calendar-month-header))

;; Display ISO week day number instead of two-letter abbreviation of day name.
(setopt calendar-day-header-array [" 7" " 1" " 2" " 3" " 4" " 5" " 6"])

;; Display numeric month.
(setopt calendar-month-header
        '(propertize
          (format "%d-%.2d" year month)
          'font-lock-face 'calendar-month-header))

;; Roughly the center of Hong Kong at zoom level 11.
;; These two variables are used by `calendar-sunrise-sunset', `sunrise-sunset', and `osm-home'.
;; According to the manual, the number of decimal places should be 1.
(setopt calendar-latitude 22.3)
(setopt calendar-longitude 114.1)
(setopt calendar-location-name "Hong Kong")

;; Display date in Org style.
(setopt calendar-date-display-form
        '((format "%s-%.2d-%.2d"
                  year
                  (string-to-number month)
                  (string-to-number day))
          (if dayname (concat " " (substring dayname 0 3)))))

;; Display time in European style.
(setopt calendar-time-display-form
        '(24-hours ":" minutes
                   (if time-zone " (") time-zone (if time-zone ")")))

;; Display today in various forms.
(setopt calendar-mode-line-format
        '((my/calendar-date-string date)
          (my/lunar-phase-date-string date)
          (my/calendar-chinese-date-string-from-gregorian date)
          (my/sexagenary-month-day-string date)
          (my/astrological-sign-string date)))
;; Increase the right margin to allow more room for mode line.
(setopt calendar-right-margin 140)

;; Adopted from https://www.gnu.org/software/emacs/manual/html_node/emacs/Calendar-Customizing.html
;; This marks today with face `calendar-today'.
(add-hook 'calendar-today-visible-hook #'calendar-mark-today)
;; Mark holidays when calendar is opened.
(add-hook 'calendar-initial-window-hook #'calendar-mark-holidays)
;; Marking diary entries (which include Org agenda items) will slow down Emacs greatly.
;;(add-hook 'calendar-initial-window-hook #'diary-mark-entries)
;; Redraw the mode line as point moves.
(add-hook 'calendar-move-hook #'calendar-update-mode-line)

(defun my/holiday-other-holidays-add ()
  "Add my holidays to `holiday-other-holidays'."
  ;; General holidays is for the United States.
  (setopt holiday-general-holidays nil)
  (setopt holiday-christian-holidays nil)

  ;; I do not know these calendars.
  (setopt holiday-hebrew-holidays nil)
  (setopt holiday-islamic-holidays nil)
  (setopt holiday-bahai-holidays nil)

  ;; They are replaced by my/holiday-other-holidays-chinese-festivals.
  (setopt holiday-oriental-holidays nil)
  ;; They are replaced by my/holiday-other-holidays-solar-term.
  (setopt holiday-solar-holidays nil)

  (setopt holiday-other-holidays (append
                                  '((my/holiday-prefix "[廿十四節氣]\t" (my/holiday-forms-to-hlist my/holiday-other-holidays-solar-term)))
                                  '((my/holiday-prefix "[香港傳統節日]\t" (my/holiday-forms-to-hlist my/holiday-other-holidays-chinese-festivals)))
                                  '((my/holiday-prefix "[NYSE Holidays]\t" (my/holiday-forms-to-hlist my/holiday-nyse-holidays)))
                                  '((my/holiday-prefix "[香港公眾假期]\t" (my/holiday-hong-kong my/holiday-hong-kong-general-holidays)))
                                  '((my/holiday-prefix "[香港法定假期]\t" (my/holiday-hong-kong my/holiday-hong-kong-statutory-holidays)))
                                  '((my/holiday-prefix "[香港週年紀念]\t" (my/holiday-forms-to-hlist
                                                                           '((my/holiday-anniversary 1997 7 1 "香港特別行政區成立")
                                                                             (my/holiday-anniversary 1949 10 1 "中華人民共和國成立")))))
                                  '((my/holiday-prefix "[生日與忌日]\t" (my/vulpea-holiday-birth-and-death)))
                                  nil)))
(add-hook 'after-init-hook #'my/holiday-other-holidays-add)

(with-eval-after-load 'my-calendar
  (setq my/calendar-business-day-holidays (append
                                           '((my/holiday-saturday))
                                           '((my/holiday-sunday))
                                           '((my/holiday-hong-kong my/holiday-hong-kong-general-holidays :strict t))
                                           nil)))

(with-eval-after-load 'calendar
  (keymap-set calendar-mode-map "M-=" #'my/calendar-count-days-region))

;; Make sure *Calendar* buffers have a sensible `default-directory'.
(defun my/calendar-mode-hook-set-default-directory ()
  "Set `default-directory' to `org-directory'."
  (setq default-directory (file-name-as-directory (expand-file-name org-directory))))

(add-hook 'calendar-mode-hook #'my/calendar-mode-hook-set-default-directory)

(provide 'init-calendar)
;;; init-calendar.el ends here
