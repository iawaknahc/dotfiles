;;; init-calc.el --- init-calc.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'xml)
(require 'iso8601)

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
        (warn "%s does not exist; Skip setting `math-additional-units'" json-filepath)
      (with-temp-buffer
        (insert-file-contents json-filepath)
        (goto-char (point-min))
        (let* (additional-units
               (json (json-parse-buffer
                      :object-type 'plist
                      :array-type 'array
                      :null-object :null
                      :false-object :false))
               (sources (plist-get json :sources)))
          (seq-do (lambda (source)
                    (let* ((base-currency (plist-get source :base_currency)))
                      ;; (NAME DEF DESC TEMP-UNIT HUMAN-DEF)
                      (push (list (intern base-currency)
                                  nil
                                  (format "*1 %s" base-currency)
                                  nil
                                  nil)
                            additional-units)
                      (seq-do (lambda (exchange-rate)
                                (let* ((currency (plist-get exchange-rate :currency))
                                       (rate (plist-get exchange-rate :rate)))
                                  ;; (NAME DEF DESC TEMP-UNIT HUMAN-DEF)
                                  (push (list
                                         (intern currency)
                                         (format "(1 / %s) %s" rate base-currency)
                                         (format "1 %s = %s %s" base-currency rate currency)
                                         nil
                                         nil)
                                        additional-units)))
                              (plist-get source :rates))))
                  sources)
          (setq math-additional-units (nreverse additional-units))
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

(provide 'init-calc)
;;; init-calc.el ends here
