;;; init-evil.el --- init-evil.el -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(defvar evil-default-state)
(defvar evil-disable-insert-state-bindings)
(defvar evil-emacs-state-modes)
(defvar evil-insert-state-modes)
(defvar evil-lookup-func)
(defvar evil-motion-state-modes)
(defvar evil-normal-state-modes)
(defvar evil-search-wrap)
(defvar evil-split-window-below)
(defvar evil-symbol-word-search)
(defvar evil-undo-system)
(defvar evil-v$-excludes-newline)
(defvar evil-vsplit-window-right)
(defvar evil-want-C-d-scroll)
(defvar evil-want-C-i-jump)
(defvar evil-want-C-u-scroll)
(defvar evil-want-Y-yank-to-eol)
(declare-function diff-hl-next-hunk "diff-hl")
(declare-function diff-hl-previous-hunk "diff-hl")
(declare-function eglot-code-actions "eglot")
(declare-function eglot-find-implementation "eglot")
(declare-function eglot-find-typeDefinition "eglot")
(declare-function eglot-rename "eglot")
(declare-function flymake-goto-next-error "flymake")
(declare-function flymake-goto-prev-error "flymake")
(declare-function my/evil-normal-p "my-evil")

(defun my/evil-search-next (f &rest args)
  "An :around advice of `evil-search-next' to make it always search forward.
Apply F with ARGS."
  (let ((isearch-forward t))
    (apply f args)))

(defun my/evil-search-previous (f &rest args)
  "An :around advice of `evil-search-previous' to make to always search backward.
Apply F with ARGS."
  ;; This is intentionally.
  ;; evil-search-previous negates isearch-forward internally.
  ;; So we always set it to t.
  (let ((isearch-forward t))
    (apply f args)))

(defun my/evil-lookup-func ()
  "Invoke `man' as a command."
  (call-interactively #'man))

;; Set the variables that does not have :set before loading evil-mode.
;; The default state is emacs state.
(setq evil-default-state 'emacs)
;; Never start with insert state.
(setq evil-insert-state-modes nil)
;; Never start with motion state.
(setq evil-motion-state-modes nil)
;; The default is emacs state already.
(setq evil-emacs-state-modes nil)
;; Use `after-change-major-mode-hook' to start in normal state.
(setq evil-normal-state-modes nil)
(setq evil-search-wrap nil)
(setq evil-v$-excludes-newline t)
;; C-x 2 is split-window-below
(setq evil-split-window-below t)
;; C-x 3 is split-window-right
(setq evil-vsplit-window-right t)
;; Make * and # search for the symbol at point.
(setq evil-symbol-word-search t)
;; Use `man' instead of `woman'.
;; `woman' cannot handle manpages like ssh_config.
;; We cannot simply pass `man' here because `man'
;; requires arguments while evil calls `evil-lookup-func' without an argument.
(setq evil-lookup-func #'my/evil-lookup-func)

;; Actually load evil-mode.
(require 'evil)

;; Set the variables that have :set so that the :set function can run.
;; Make insert state just like emacs state.
(setopt evil-disable-insert-state-bindings t)
;; I used to set `evil-want-C-u-scroll' to t.
;; But we are using Emacs, C-u should be `universal-argument'.
(setopt evil-want-C-u-scroll nil)
;; Since C-u does not scroll,
;; C-d should not scroll.
(setopt evil-want-C-d-scroll nil)
;; We will rebind `evil-jump-forward' below.
;; Thus, the default binding can be reset.
(setopt evil-want-C-i-jump nil)
;; This matches the behavior of Neovim.
(setopt evil-want-Y-yank-to-eol t)
;; Make CTRL-r work.
(setopt evil-undo-system 'undo-redo)

;; Rebind `evil-jump-forward' to `<control-i>'.
;; This only makes sense if the physical control-i and the physical tab are made separate,
;; otherwise, it is a no-op because `<tab>' is mapped to `[9]' in `function-key-map'.
;; The separation is done in `init-keymap.el'.
;; The motivation of this rebinding is to reserve TAB for org-mode `org-cycle'.
;; In addition, it is very nice to have `<control-i>' to jump forward, and
;; `C-o' to jump backward.
(keymap-set evil-motion-state-map "<control-i>" #'evil-jump-forward)

;; I do not use `evil-scroll-page-down' or `evil-scroll-page-up',
;; so replace their bindings to scroll half page.
(keymap-set evil-motion-state-map "C-f" #'evil-scroll-down)
(keymap-set evil-motion-state-map "C-b" #'evil-scroll-up)
;; We have to bind C-d to `ignore', otherwise, `delete-char' is invoked.
(keymap-set evil-motion-state-map "C-d" #'ignore)

;; Neovim-like LSP keybindings.
(keymap-set evil-normal-state-map "g r a" #'eglot-code-actions)
(keymap-set evil-visual-state-map "g r a" #'eglot-code-actions)
(keymap-set evil-normal-state-map "g r n" #'eglot-rename)
(keymap-set evil-normal-state-map "g r t" #'eglot-find-typeDefinition)
(keymap-set evil-normal-state-map "g r i" #'eglot-find-implementation)
(keymap-set evil-normal-state-map "g r r" #'xref-find-references)

;; Neovim-like comment keybindings.
(evil-define-operator my/evil-comment (beg end)
  "Comment or uncomment the lines from BEG to END."
  :type line
  (interactive "<r>")
  (comment-or-uncomment-region beg end))
(keymap-set evil-normal-state-map "g c" #'my/evil-comment)
(keymap-set evil-visual-state-map "g c" #'my/evil-comment)

;; Make n and N have deterministic direction.
(advice-add 'evil-search-next :around #'my/evil-search-next)
(advice-add 'evil-search-previous :around #'my/evil-search-previous)

;; Navigate between hunks.
(evil-define-motion my/evil-diff-hl-next-hunk (count)
  "Move point to the beginning of next hunk."
  :type inclusive
  :jump t
  (dotimes (_ (or count 1))
    (diff-hl-next-hunk)))
(evil-define-motion my/evil-diff-hl-prev-hunk (count)
  "Move point to the beginning of previous hunk."
  :type inclusive
  :jump t
  (dotimes (_ (or count 1))
    (diff-hl-previous-hunk)))
(evil-define-key '(normal visual motion) 'diff-hl-mode (kbd "]h") #'my/evil-diff-hl-next-hunk)
(evil-define-key '(normal visual motion) 'diff-hl-mode (kbd "[h") #'my/evil-diff-hl-prev-hunk)

;; Navigate between Flymake errors.
;; The choice of "d" is inspired by Neovim ":help ]d-default"
(evil-define-motion my/evil-flymake-next-error (count)
  "Move point to the beginning of next Flymake error."
  :type inclusive
  :jump t
  (flymake-goto-next-error count))
(evil-define-motion my/evil-flymake-prev-error (count)
  "Move point to the beginning of previous Flymake error."
  :type inclusive
  :jump t
  (flymake-goto-prev-error count))
(evil-define-key '(normal visual motion) 'flymake-mode (kbd "]d") #'my/evil-flymake-next-error)
(evil-define-key '(normal visual motion) 'flymake-mode (kbd "[d") #'my/evil-flymake-prev-error)

;; Make "w" works more like Vim.
;; In particular, underscore should be a word character.
;; See https://evil.readthedocs.io/en/latest/faq.html#underscore-is-not-a-word-character
(keymap-set evil-outer-text-objects-map "w" #'evil-a-symbol)
(keymap-set evil-inner-text-objects-map "w" #'evil-inner-symbol)
(keymap-set evil-outer-text-objects-map "o" #'evil-a-word)
(keymap-set evil-inner-text-objects-map "o" 'evil-inner-word)
(defalias 'forward-evil-word 'forward-evil-symbol)

(with-eval-after-load 'project
  (keymap-set evil-normal-state-map "SPC" project-prefix-map)
  (keymap-set evil-motion-state-map "SPC" project-prefix-map))

(add-hook 'after-init-hook #'evil-mode)

(defun my/evil-after-change-major-mode-hook ()
  "Enable Evil-Mode normal state."
  (when (and (my/evil-normal-p)
             (not (evil-normal-state-p)))
    (evil-normal-state)))

(add-hook 'after-change-major-mode-hook #'my/evil-after-change-major-mode-hook)

(provide 'init-evil)
;;; init-evil.el ends here
