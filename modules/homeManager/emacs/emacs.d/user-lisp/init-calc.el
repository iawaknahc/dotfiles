;;; init-calc.el --- init-calc.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'calc-units)
(require 'iso8601)
(require 'xml)

(defvar calc-date-format)
(defvar math-additional-units)
(defvar math-units-table)
(declare-function math-format-date "calc-forms")
(declare-function math-format-number "calc")
(declare-function math-read-number "calc")
(declare-function my/call-command "my-lib")

(defun calcFunc-xirr (dates amounts)
  "Compute XIRR for DATES and AMOUNTS, using pyxirr.py which is backed by pyxirr.
DATES is a Calc vector containing dates.
AMOUNTS is a Calc vector containing numbers."
  (let* ((date-list (cdr dates))
         (amt-list  (cdr amounts))
         (calc-date-format '(YYYY "-" MM "-" DD))
         (date-vec (seq-into (seq-map #'math-format-date date-list) 'vector))
         (amt-vec (seq-into (seq-map #'math-format-number amt-list) 'vector))
         (input `(:dates ,date-vec :amounts ,amt-vec))
         (serialized-input (json-serialize input))
         (stdin (make-temp-file "calc-xirr")))
    (unwind-protect
        (progn
          (with-temp-file stdin
            (insert serialized-input))
          (math-read-number (my/call-command :stdin stdin :program "pyxirr-cli.py" :args '("xirr"))))
      (delete-file stdin))))

(defun calcFunc-xnpv (rate dates amounts)
  "Compute XNPV for RATE, DATES and AMOUNTS.
It uses pyxirr.py which is backed by pyxirr.
RATE is a Calc number, like (float 3 -2).
DATES is a Calc vector containing dates.
AMOUNTS is a Calc vector containing numbers."
  (let* ((date-list (cdr dates))
         (amt-list  (cdr amounts))
         (calc-date-format '(YYYY "-" MM "-" DD))
         (date-vec (seq-into (seq-map #'math-format-date date-list) 'vector))
         (amt-vec (seq-into (seq-map #'math-format-number amt-list) 'vector))
         (input `(:rate ,(math-format-number rate) :dates ,date-vec :amounts ,amt-vec))
         (serialized-input (json-serialize input))
         (stdin (make-temp-file "calc-xnpv")))
    (unwind-protect
        (progn
          (with-temp-file stdin
            (insert serialized-input))
          (math-read-number (my/call-command :stdin stdin :program "pyxirr-cli.py" :args '("xnpv"))))
      (delete-file stdin))))

(defconst my/calc-currency-exchange-rates-json-filepath
  "~/.local/state/currency/exchange_rates.json"
  "The filepath to the exchange rates JSON file.")

(defvar my/calc-currency-exchange-rates-timer
  nil
  "The timer that runs `my/calc-currency-exchange-rates-load' periodically.")

(defun my/calc-currency-exchange-rates-load ()
  "Load currency exchange rates into `math-additional-units'."
  (interactive)
  (let ((json-filepath (expand-file-name my/calc-currency-exchange-rates-json-filepath)))
    (if (not (file-exists-p json-filepath))
        (warn "%s does not exist; Skip changing `math-additional-units'" json-filepath)
      (with-temp-buffer
        (insert-file-contents json-filepath)
        (goto-char (point-min))
        (let* (first-base-currency
               (json (json-parse-buffer
                      :object-type 'plist
                      :array-type 'array
                      :null-object :null
                      :false-object :false))
               (sources (plist-get json :sources)))
          (seq-do (lambda (source)
                    (let* ((base-currency (plist-get source :base_currency)))
                      ;; Assume the base currency of the first source
                      ;; contains exchange rate for the base currency in other sources.
                      (unless first-base-currency
                        (setq first-base-currency base-currency))
                      (seq-do (lambda (exchange-rate)
                                (let* ((currency (plist-get exchange-rate :currency))
                                       (rate (plist-get exchange-rate :rate)))
                                  ;; (NAME DEF DESC TEMP-UNIT HUMAN-DEF)
                                  (setf (alist-get (intern currency) math-additional-units)
                                        (list (format "(1 / %s) %s" rate base-currency)
                                              (format "1 %s = %s %s" base-currency rate currency)
                                              nil
                                              nil))))
                              (plist-get source :rates))))
                  sources)
          ;; Calc treats `math-additional-units' as an alist,
          ;; so we will only write the base currency of the first source.
          (when first-base-currency
            (setf (alist-get (intern first-base-currency) math-additional-units)
                  (list nil
                        (format "*1 %s" first-base-currency)
                        nil
                        nil)))
          ;; Set it to nil to ask Calc to rebuild it.
          (setq math-units-table nil)
          (message "Loaded currency exchange rates into `math-additional-units'."))))))

;;;###autoload
(define-minor-mode my/calc-currency-exchange-rates-mode
  "Keep `math-additional-units' up to date with the exchange rates JSON file.

When enabled, run `my/calc-currency-exchange-rates-load',
and run it again every hour with a timer.

When disabled, the timer is canceled."
  :global t
  :group 'calc
  (when my/calc-currency-exchange-rates-timer
    (cancel-timer my/calc-currency-exchange-rates-timer)
    (setq my/calc-currency-exchange-rates-timer nil))
  (when my/calc-currency-exchange-rates-mode
    (my/calc-currency-exchange-rates-load)
    (setq my/calc-currency-exchange-rates-timer
          (run-at-time 3600 3600 #'my/calc-currency-exchange-rates-load))))

(add-hook 'after-init-hook #'my/calc-currency-exchange-rates-mode)

;; Imperial units.
(setf (alist-get 'qtUK math-additional-units)   '("(1 / 4) galUK"   "Imperial quart" nil nil))
(setf (alist-get 'ptUK math-additional-units)   '("(1 / 8) galUK"   "Imperial pint" nil nil))
(setf (alist-get 'flozUK math-additional-units) '("(1 / 160) galUK" "Imperial fluid ounce" nil nil))
(setf (alist-get 'ozflUK math-additional-units) '("(1 / 160) galUK" "Imperial fluid ounce" nil nil))

;; Hong Kong units.
(setf (alist-get 'cattyHK math-additional-units) '("60478982*10^(-8) kg" "香港街市 斤" nil nil))
(setf (alist-get 'kanHK math-additional-units)   '("cattyHK"             "香港街市 斤" nil nil))
(setf (alist-get 'ganHK math-additional-units)   '("cattyHK"             "香港街市 斤" nil nil))
(setf (alist-get 'taelHK math-additional-units)  '("(1 / 16) cattyHK"    "香港街市 兩" nil nil))
(setf (alist-get 'leungHK math-additional-units) '("taelHK"              "香港街市 兩" nil nil))
(setf (alist-get 'loengHK math-additional-units) '("taelHK"              "香港街市 兩" nil nil))
(setf (alist-get 'maceHK math-additional-units)  '("(1 / 160) cattyHK"   "香港街市 錢" nil nil))
(setf (alist-get 'tsinHK math-additional-units)  '("maceHK"              "香港街市 錢" nil nil))
(setf (alist-get 'cinHK math-additional-units)   '("maceHK"              "香港街市 錢" nil nil))
(setf (alist-get 'piculHK math-additional-units) '("100 cattyHK"         "香港街市 擔" nil nil))
(setf (alist-get 'tamHK math-additional-units)   '("piculHK"             "香港街市 擔" nil nil))
(setf (alist-get 'daamHK math-additional-units)  '("piculHK"             "香港街市 擔" nil nil))

;; Set it to nil to ask Calc to rebuild it.
(setq math-units-table nil)

(provide 'init-calc)
;;; init-calc.el ends here
