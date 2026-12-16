;;; init-completion-styles.el --- init-completion-styles.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defvar orderless-affix-dispatch-alist)
(defvar orderless-component-separator)

(defun my/no-filter-all-completions (string collection pred _point)
  "Just call `all-completions' with STRING, COLLECTION, PRED.
POINT is ignored."
  (all-completions string collection pred))

(add-to-list
 'completion-styles-alist
 '(my/no-filter
   always
   my/no-filter-all-completions
   "Accept all candidates from the collection unfiltered."))

(defun my/orderless-literal-suffix (component)
  "Match COMPONENT as a literal suffix string."
  `(seq (literal ,component) string-end))

;; Use Orderless everything.
(setq completion-styles '(orderless basic))
;; It is known that gnus will modify completion-category-defaults to add (email (styles substring partial-completion)).
;; But it is not a big deal because I do not complete email, at least for now.
;;
;; In the readme of Orderless, it is explicitly stated that orderless cannot be used with file.
;; So we use basic.
;; Note that partial-completion must not be used.
;; In a remote directory with thousands of files, partial-completion will cause TRAMP to use
;; too much memory.
;; There will be many garbage collection cycles between keystrokes, causing a noticeable lag.
(setq completion-category-defaults
      '((file (styles basic))
        (my/launcher-item (styles my/no-filter))))
;; Set the separators to be one or more SPC, underscore, or hyphen.
;; The default is one or more SPC, which does not work well for Corfu with auto-completion.
;; With underscore and hyphen added, I can type `foo_bar` to means `foo bar`.
;; Note that corfu-separator is left unchanged and set to SPC by default.
(setq orderless-component-separator (rx (+ (in "- _"))))

;; Make all completion styles ignore case.
;; In particular, the completion style used by Eglot `eglot--dumb-flex' is also made
;; to ignore case.
;; This is necessary because otherwise, typing "expenses" in a beancount buffer
;; will not match account names starting with "Expenses".
(setq completion-ignore-case t)
(setq read-buffer-completion-ignore-case t)
(setq read-file-name-completion-ignore-case t)

(with-eval-after-load 'orderless
  ;; Add `foo$` to match the end of the candidate literally.
  ;; No idea why it is not included by default while `^foo` is included.
  (add-to-list 'orderless-affix-dispatch-alist `(?$ . ,#'my/orderless-literal-suffix)))

(provide 'init-completion-styles)
;;; init-completion-styles.el ends here
