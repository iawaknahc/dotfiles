;;; init-margin.el --- init-margin.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(declare-function diff-hl-add-highlighting "diff-hl")
(declare-function outline--fix-buttons "outline")

;;;; Reserve spaces in the left margin.
(setq-default
 ;; 1 column for `diff-hl-margin-mode'.
 ;;
 ;; Up to 1 column for `flymake-indicator-type' and `flymake-margin-indicators-string'.
 ;; Note that as of Emacs 31, Flymake draws one indicator per diagnostic on each line.
 ;; So a line with many diagnostics can overflow.
 ;;
 ;; 1 column for `hs-show-indicators' and `hs-indicator-type'.
 ;; hideshow automatically adjusts `left-margin-width' itself.
 ;; See https://github.com/emacs-mirror/emacs/blob/emacs-31.1/lisp/progmodes/hideshow.el#L1600
 ;; So no need to reserve space for hideshow.
 ;;
 ;; 1 column for `outline-minor-mode-use-buttons'.
 ;; outline automatically adjusts `left-margin-width' itself.
 ;; See https://github.com/emacs-mirror/emacs/blob/emacs-31.1/lisp/outline.el#L588-L589
 ;; So no need to reserve space for outline.
 left-margin-width 2)

;;;; Control the order.
;; We now have 4 features that may write to the left margin by putting overlays.
;; Overlays are first ordered by position, and then by priority.
;; diff-hl, hideshow, and outline put the overlays at the beginning of the line.
;; We must assign unique and fixed priority to the overlays produced by them.
;; The overlays produced by Flymake have position same as the diagnostic,
;; which typically is not the beginning of the line.
;; It implies that the natural order of Flymake overlays is the last.
;;
;; The priority of the overlays produced by hideshow is -50.
;; See https://github.com/emacs-mirror/emacs/blob/emacs-31.1/lisp/progmodes/hideshow.el#L1085
;; We want the overlays produced by diff-hl to stay as vertical straight line,
;; so they must have the most negative priority to come first in the left margin.
;; A priority of -60 is assigned to diff-hl.
;; A priority of -40 is assigned to outline,
;; so the overlays of outline sit next to the overlays of hideshow.

(defun my/diff-hl-set-priority (ov)
  "See above comment for details.

OV is always returned because this is a :filter-return advice."
  (overlay-put ov 'priority -60)
  ov)
(with-eval-after-load 'diff-hl
  (advice-add #'diff-hl-add-highlighting :filter-return #'my/diff-hl-set-priority))

(defun my/outline-set-priority (ret)
  "See above comment for details.

RET is expected to be (jit-lock-bounds BEG . END).
RET is always returned because this is a :filter-return advice."
  (pcase ret
    (`(jit-lock-bounds ,beg . ,end)
     (dolist (ov (overlays-in beg end))
       (when (overlay-get ov 'outline-button)
         (overlay-put ov 'priority -40)))))
  ret)
(with-eval-after-load 'outline
  (advice-add #'outline--fix-buttons :filter-return #'my/outline-set-priority))

(provide 'init-margin)
;;; init-margin.el ends here
