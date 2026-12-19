;;; init-completion-at-point.el --- init-completion-at-point.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defvar corfu-auto)
(defvar corfu-auto-delay)
(defvar corfu-auto-prefix)
(defvar corfu-auto-trigger)
(defvar corfu-map)
(defvar corfu-max-width)
(defvar corfu-popupinfo-delay)
(defvar corfu-preselect)
(defvar tempel--active)
(declare-function consult-completion-in-region "consult")
(declare-function corfu-complete "corfu")
(declare-function corfu-popupinfo-mode "corfu-popupinfo")
(declare-function global-corfu-mode "corfu")
(declare-function tempel-next "tempel")
(declare-function yas-active-snippets "yasnippet")
(declare-function yas-next-field "yasnippet")

;; Preselect the prompt, that is, what was typed.
;; Use corfu-next select the first candidate.
(setq corfu-preselect 'prompt)
;; The default is 100, which is too large.
(setq corfu-max-width 50)
;; Enable auto completion.
(setq corfu-auto t)
;; FIXME: corfu-auto-delay seems to have timing issue.
;; If I set corfu-auto-delay to 0.1, in the scratch buffer.
;; 1. I type ., see the candidates from `elisp-completion-at-point'.
;; 2. I type /, see nothing, while I expect to see candidates from `cape-file'.
;;
;; If corfu-auto-delay is 0 or 0.2, or 0.3, this issue does not appear.
(setq corfu-auto-delay 0.2)
;; Start auto completion when there is 1 character before point.
(setq corfu-auto-prefix 1)
;; No characters can override `corfu-auto-prefix'.
(setq corfu-auto-trigger "")
(setq corfu-popupinfo-delay '(0.1 . 0.1))

(defun corfu-move-to-minibuffer ()
  "Transfer completion to the minibuffer."
  (interactive)
  (pcase completion-in-region--data
    (`(,beg ,end ,table ,pred ,extras)
     (let ((completion-extra-properties extras)
           completion-cycle-threshold completion-cycling)
       (consult-completion-in-region beg end table pred)))))

(defun corfu-complete-or-tempel-next-or-yas-next-field ()
  "Invoke either `corfu-complete', `tempel-next' or `yas-next-field'.

The name of this command must start with corfu-.
See https://github.com/minad/corfu/blob/2.16/corfu.el#L1143"
  (interactive)
  (or (corfu-complete)
      (and (bound-and-true-p tempel--active)
           (tempel-next 1))
      (and (bound-and-true-p yas-minor-mode)
           (yas-active-snippets)
           (yas-next-field))))

(with-eval-after-load 'corfu
  (keymap-unset corfu-map "<up>") ; <up> is an alias of C-p.
  (keymap-unset corfu-map "<down>") ; <down> is an alias of C-n.
  (keymap-unset corfu-map "M-n") ; M-n is an alias of C-n.
  (keymap-unset corfu-map "M-p") ; M-p is an alias of C-p.
  (keymap-unset corfu-map "M-SPC") ; M-SPC is Spotlight on macOS.
  (keymap-unset corfu-map "C-M-i") ; `C-M-i` is completion-at-point.
  (keymap-unset corfu-map "M-g") ; M-g is corfu-info-location, which I do not use.
  (keymap-unset corfu-map "M-h") ; M-g is corfu-info-documentation, which I do not use.
  (keymap-unset corfu-map "<remap> <move-beginning-of-line>")
  (keymap-unset corfu-map "<remap> <move-end-of-line>")
  ;; By default, TAB is bound to `corfu-complete'.
  ;; When no candidate is selected, `corfu-complete' calls `corfu-expand'.
  ;; When no candidate is selected, `corfu-expand' expands the common prefix of all candidates.
  ;; When a candidate is selected, `corfu-expand' calls `corfu-complete'.
  ;; When a candidate is selected, `corfu-complete' calls `corfu-insert'.
  ;; When a candidate is selected, `corfu-insert' inserts the candidate.
  ;; `corfu-complete' return non-nil if it has done something noticeable.
  ;;
  ;; Therefore, TAB does the following
  ;; 1. When no candidate is selected, expands the common prefix of all candidates.
  ;;    If no common prefix can be expanded, nothing is done and nil is returned.
  ;; 2. Otherwise, inserts the selected candidate.
  ;;
  ;; TAB is also bound in `tempel-map' and `yas-keymap'.
  ;; When no candidate is selected, and no common prefix can be expanded,
  ;; I want to fall back to `tempel-next' or `yas-next-field'.
  (keymap-set corfu-map "TAB" #'corfu-complete-or-tempel-next-or-yas-next-field)
  ;; C-i is TAB so C-M-i is actually M-TAB.
  ;; On macOS, command+tab switches between applications.
  ;; So we have to use C-M-i.
  (keymap-set corfu-map "C-M-i" #'corfu-move-to-minibuffer))

;; Enable Corfu mode in minibuffer where completion-at-point-functions is set, and in all buffers.
;; Previously I just enabled it in text-mode and prog-mode.
;; It does not come with an API to enable in minibuffer specifically.
;; So global-corfu-mode has to be used.
;; Enable in the minibuffer is essential for commands like M-:
(add-hook 'after-init-hook #'global-corfu-mode)
(add-hook 'after-init-hook #'corfu-popupinfo-mode)

(provide 'init-completion-at-point)
;;; init-completion-at-point.el ends here
