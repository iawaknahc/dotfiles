;;; init-outline-minor-mode.el --- init-outline-minor-mode.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defvar outline-minor-mode-cycle)
(defvar outline-minor-mode-highlight)
(defvar outline-minor-mode-map)
(defvar outline-minor-mode-use-buttons)
(defvar outline-blank-line)
(declare-function outline-demote "outline")
(declare-function outline-move-subtree-down "outline")
(declare-function outline-move-subtree-up "outline")
(declare-function outline-promote "outline")

;; Bind TAB and <backtab> in `outline-minor-mode-cycle-map'.
(setq outline-minor-mode-cycle t)
;; The possible values are nil, t, append, and override.
;; In a Elisp buffer,
;; - override will override the major mode font lock, so it is bad.
;; - append will highlight all defuns, so it is bad.
;; - t will have no effect because the major mode font lock is in effect.
;; So the only sensible value is nil, which is also the default.
(setq outline-minor-mode-highlight nil)
;; Show an indicator on Outline headings.
(setq outline-minor-mode-use-buttons 'in-margins)
;; Leave the blank line before the next heading visible when folding.
;; Otherwise the fold ends at that blank line's beginning, and margin
;; indicators of overlays there (e.g. diff-hl) show on the folded heading's line,
;; breaking the assumption that diff-hl should only occupy at most 1 column
;; in the left margin.
(setq outline-blank-line t)

;; Muscle memory from org-mode.
(with-eval-after-load 'outline
  (keymap-set outline-minor-mode-map "M-<right>" #'outline-demote)
  (keymap-set outline-minor-mode-map "M-<left>"  #'outline-promote)
  (keymap-set outline-minor-mode-map "M-<down>"  #'outline-move-subtree-down)
  (keymap-set outline-minor-mode-map "M-<up>"    #'outline-move-subtree-up))

;; Enable `outline-minor-mode' in beancount buffers because
;; these buffers typically have many lines.
(add-hook 'beancount-ts-mode-hook #'outline-minor-mode)
;; Enable `outline-minor-mode' in Elisp buffers because
;; most Elisp files contain outlines.
(add-hook 'emacs-lisp-mode-hook #'outline-minor-mode)

(provide 'init-outline-minor-mode)
;;; init-outline-minor-mode.el ends here
