;;; init-magit.el --- init-magit.el -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(declare-function git-commit-collapse-diff "git-commit")
(declare-function git-commit-setup-capf "git-commit")

(with-eval-after-load 'git-commit
  ;; Since Magit 4.6.0, the diff in gitcommit is folded by Magit by default.
  ;; See https://github.com/magit/magit/commit/e36e64dbd50060fc6f67ad2bba5ff2579531d017
  (remove-hook 'git-commit-setup-hook #'git-commit-collapse-diff)
  ;; We use `cape-dabbrev', and it is set up for `text-mode'.
  ;; So we actually do not need `dabbrev-capf'.
  ;; A private function used by `dabbrev-capf' `dabbrev--abbrev-at-point' may
  ;; signal (user-error "No possible abbreviation preceding point").
  (remove-hook 'git-commit-setup-hook #'git-commit-setup-capf))

(provide 'init-magit)
;;; init-magit.el ends here
