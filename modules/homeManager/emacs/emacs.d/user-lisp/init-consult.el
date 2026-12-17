;;; init-consult.el --- init-consult.el -*- lexical-binding: t; -*-
;;; Commentary:
;;
;;; Code:

(declare-function consult-bookmark "consult")
(declare-function consult-buffer "consult")
(declare-function consult-buffer-other-window "consult")
(declare-function consult-goto-line "consult")
(declare-function consult-imenu "consult-imenu")
(declare-function consult-yank-pop "consult")

;; `consult-buffer' and `consult-buffer-other-window'
;; show other things like files, which I do not need.
;; C-x b
;;(keymap-global-set "<remap> <switch-to-buffer>" #'consult-buffer)
;; C-x 4 b
;;(keymap-global-set "<remap> <switch-to-buffer-other-window>" #'consult-buffer-other-window)

;; Compared to `bookmark-jump', `consult-bookmark' shows preview,
;; which I do not need.
;; C-x r b
;;(keymap-global-set "<remap> <bookmark-jump>" #'consult-bookmark)

;; M-y
(keymap-global-set "<remap> <yank-pop>" #'consult-yank-pop)

;; M-g g or M-g M-g
(keymap-global-set "<remap> <goto-line>" #'consult-goto-line)

;; C-x p b
;; We configure `project-ignore-buffer-conditions'.
;; It is respected by `project-switch-to-buffer', not by `consult-project-buffer'.
;;(keymap-global-set "<remap> <project-switch-to-buffer>" #'consult-project-buffer)

;; M-g i
(keymap-global-set "<remap> <imenu>" #'consult-imenu)

(provide 'init-consult)
;;; init-consult.el ends here
