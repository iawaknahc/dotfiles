;;; init-magit.el --- init-magit.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defvar git-commit-major-mode)
(defvar project-ignore-buffer-conditions)
(declare-function git-commit-collapse-diff "git-commit")
(declare-function git-commit-elisp-text-mode "git-commit")
(declare-function git-commit-setup-capf "git-commit")

;; Edit commit messages in a major mode that no other mode derives from,
;; so that Eglot can start harper-ls for commit messages only.
;; With the default `text-mode', the server would also take over every other
;; `text-mode' derivative in the project, such as `yaml-ts-mode'.
;; See init-eglot.el.
(setq git-commit-major-mode #'git-commit-elisp-text-mode)

(with-eval-after-load 'git-commit
  ;; Since Magit 4.6.0, the diff in gitcommit is folded by Magit by default.
  ;; See https://github.com/magit/magit/commit/e36e64dbd50060fc6f67ad2bba5ff2579531d017
  (remove-hook 'git-commit-setup-hook #'git-commit-collapse-diff)
  ;; We use `cape-dabbrev', and it is set up for `text-mode'.
  ;; So we actually do not need `dabbrev-capf'.
  ;; A private function used by `dabbrev-capf' `dabbrev--abbrev-at-point' may
  ;; signal (user-error "No possible abbreviation preceding point").
  (remove-hook 'git-commit-setup-hook #'git-commit-setup-capf))

;; We access Magit with `magit-status'.
(with-eval-after-load 'project
  (add-to-list 'project-ignore-buffer-conditions (rx string-start "magit")))

(provide 'init-magit)
;;; init-magit.el ends here
