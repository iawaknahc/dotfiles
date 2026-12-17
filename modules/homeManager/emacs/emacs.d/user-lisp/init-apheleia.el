;;; init-apheleia.el --- init-apheleia.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'cl-lib)

(defvar project-ignore-buffer-conditions)
(defvar apheleia-formatters)
(defvar apheleia-mode)
(defvar apheleia-mode-alist)
(declare-function apheleia-mode "apheleia")
(declare-function my/call-process "my-lib")
(declare-function my/org-fmt-headline-blank-lines "my-org")
(declare-function my/org-fmt-whitespace "my-org")
(declare-function org-align-tags "org")
(declare-function org-indent-region "org")
(declare-function org-table-align "org-table")
(declare-function org-table-map-tables "org-table")

(add-hook 'conf-mode-hook #'apheleia-mode)
(add-hook 'prog-mode-hook #'apheleia-mode)
(add-hook 'text-mode-hook #'apheleia-mode)

(cl-defun my/org-fmt (&key scratch callback &allow-other-keys)
  "An Apheleia-compatible formatter function.
Format SCRATCH, and then invoke CALLBACK."
  (with-current-buffer scratch
    ;; Apheleia uses `insert-buffer-substring',
    ;; which may retain text properties like read-only.
    ;; See https://github.com/radian-software/apheleia/blob/v4.6.0/apheleia-formatters.el#L1224
    ;; We strip all text properties such that the following functions
    ;; can always write to the buffer.
    (let ((inhibit-read-only t))
      (set-text-properties (point-min) (point-max) nil))
    (org-mode)
    (org-table-map-tables #'org-table-align 'quietly)
    (org-align-tags 'all)
    (org-indent-region (point-min) (point-max))
    (my/org-fmt-headline-blank-lines)
    (my/org-fmt-whitespace)
    (funcall callback)))

;; Alpheleia is written in a way that even apheleia-mode is autoloaded,
;; most of its dependencies are not loaded until the first save.
;; Therefore, `apheleia-formatters' and `apheleia-mode-alist' only exist
;; when we actually save a file, or invoke (require apheleia) directly.
(with-eval-after-load 'apheleia
  ;; These formatters are not included by default.
  (setf (alist-get 'fnlfmt apheleia-formatters) '("fnlfmt" "-"))
  (setf (alist-get 'nufmt apheleia-formatters) '("nufmt" file))

  ;; The built-in stylua configuration is '("stylua" "-"), which is too simple.
  ;; Use the configuration from conform.nvim
  ;; See https://github.com/stevearc/conform.nvim/blob/v9.1.0/lua/conform/formatters/stylua.lua
  (setf (alist-get 'stylua apheleia-formatters) '("stylua" "--search-parent-directories" "--respect-ignores" "--stdin-filepath" filepath "-"))

  ;; The built-in ruff formatter uses `fill-column' as line-length.
  ;; We want ruff to behave deterministically.
  (setf (alist-get 'ruff apheleia-formatters)
        '("ruff"
          "format"
          "--force-exclude"
          "--stdin-filename" filepath
          "-"))

  ;; The built-in ruff-sort formatter selects I.
  ;; Here we select I001.
  ;; See https://docs.astral.sh/ruff/rules/#isort-i
  (setf (alist-get 'ruff-sort apheleia-formatters)
        '("ruff"
          "check"
          "--fix"
          "--fix-only"
          "--force-exclude"
          "--select=I001"
          "--no-cache"
          "--exit-zero"
          "--stdin-filename" filepath
          "-"))

  ;; The built-in prettier formatters pass --use-tabs conditionally.
  ;; We do not want that.
  (setf (alist-get 'prettier-javascript apheleia-formatters)
        '("apheleia-npx"
          "prettier"
          "--parser=babel"
          "--stdin-filepath" filepath))
  (setf (alist-get 'prettier-typescript apheleia-formatters)
        '("apheleia-npx"
          "prettier"
          "--parser=typescript"
          "--stdin-filepath" filepath))
  (setf (alist-get 'prettier-css apheleia-formatters)
        '("apheleia-npx"
          "prettier"
          "--parser=css"
          "--stdin-filepath" filepath))
  (setf (alist-get 'prettier-html apheleia-formatters)
        '("apheleia-npx"
          "prettier"
          "--parser=html"
          "--stdin-filepath" filepath))
  (setf (alist-get 'prettier-json apheleia-formatters)
        '("apheleia-npx"
          "prettier"
          "--parser=json"
          "--stdin-filepath" filepath))

  ;; The built-in bean-format formatter uses input.
  ;; But it actually supports reading from stdin directly.
  (setf (alist-get 'bean-format apheleia-formatters)
        '("bean-format" "-"))
  (setf (alist-get 'bean-trim apheleia-formatters)
        '("bean-trim.py"))

  (setf (alist-get 'my/org-fmt apheleia-formatters) #'my/org-fmt)

  ;; This formatter is not associated with yaml-ts-mode.
  ;; It is meant to be run manually to turn a JSON-like YAML document
  ;; into a normal block YAML document.
  (setf (alist-get 'yq-yaml apheleia-formatters)
        '("yq"
          "--prettyPrint"
          "--no-colors"
          "--input-format" "yaml"
          "--output-format" "yaml"))

  ;; Replace `apheleia-mode-alist' with the following value.
  ;; By default, apheleia-mode-alist is pre-configured with many formatters for many major modes.
  ;; Keeping them enabled will definitely interfere with LSP.
  (setq
   apheleia-mode-alist
   '(
     ;; Shell
     (sh-mode . shfmt)
     (bash-ts-mode . shfmt)
     ;; Python
     (python-mode . (ruff-isort ruff))
     (python-ts-mode . (ruff-isort ruff))
     ;; Nushell
     (nushell-ts-mode . nufmt)
     ;; Fennel
     (fennel-mode . fnlfmt)
     ;; Beancount
     (beancount-ts-mode . (bean-format bean-trim))
     ;; Lua
     (lua-mode . stylua)
     (lua-ts-mode . stylua)
     ;; Lisp
     (lisp-mode . lisp-indent)
     (emacs-lisp-mode . lisp-indent)
     (common-lisp-mode . lisp-indent)
     ;; Org
     (org-mode . my/org-fmt)
     ;; Prettier
     (css-mode . prettier-css)
     (css-ts-mode . prettier-css)
     (js-mode . prettier-javascript)
     (js-ts-mode . prettier-javascript)
     (js-jsx-mode . prettier-javascript)
     (json-ts-mode . prettier-json)
     (typescript-mode . prettier-typescript)
     (typescript-ts-mode . prettier-typescript)
     (tsx-ts-mode . prettier-typescript)
     (html-ts-mode . prettier-html)
     (mhtml-ts-mode . prettier-html))))

;; yamlfmt needs the file path to the file being formatted
;; to determine whether the file is excluded or not.
;; When a file path is given to yamlfmt,
;; yamlfmt always writes the formatted output in-place.
;; Apheleia offers several mechanisms to integrate with formatters,
;; but none of them work for yamlfmt.
;;
;; 1. `file'
;;    `file' is the file path to the file,
;;    but Apheleia expects stdout.
;;    yamlfmt never writes to stdout in its Format mode.
;;    See https://github.com/google/yamlfmt/blob/main/docs/command-usage.md#format
;; 2. `filepath'
;;    `filepath' is the file path to the file,
;;    but the buffer is passed as stdin.
;;    yamlfmt does not support this pattern yet.
;;    See https://github.com/google/yamlfmt/issues/299
;;    FIXME: Revisit yamlfmt with Apheleia
;; 3. `input', `output', or `inplace'
;;    Apheleia writes the contents to a temporary file.
;;    Thus the file path is not the original one.
;;    yamlfmt requires the original file path to match
;;    against the exclude rules.
;;
;; So we fall back to the old way.
;; Just use an `after-save-hook' to invoke yamlfmt.
(defun my/apheleia-yamlfmt-save-hook ()
  "Invoke yamlfmt on the file-visiting buffer."
  ;; Only format when `apheleia-mode' is turned on.
  (when apheleia-mode
    (when-let* ((filename (buffer-file-name))
                ((not (file-remote-p filename)))
                (exit-code-and-stderr (with-temp-buffer
                                        (cons (my/call-process
                                               :stdout t
                                               :stderr t
                                               :program "yamlfmt"
                                               :args (list filename))
                                              (buffer-string)))))
      (unless (eql (car exit-code-and-stderr) 0)
        (error "Command yamlfmt exited with %s: %s" (car exit-code-and-stderr) (cdr exit-code-and-stderr)))
      (unless (verify-visited-file-modtime)
        (revert-buffer :ignore-auto :noconfirm :preserve-modes)))))
(defun my/apheleia-yamlfmt-integration ()
  "Add `my/apheleia-yamlfmt-save-hook' to `after-save-hook'."
  (add-hook 'after-save-hook #'my/apheleia-yamlfmt-save-hook nil t))
(add-hook 'yaml-ts-mode-hook #'my/apheleia-yamlfmt-integration)

;; Hide unwanted buffers.
(with-eval-after-load 'project
  (add-to-list 'project-ignore-buffer-conditions (rx string-start "*apheleia-")))

(provide 'init-apheleia)
;;; init-apheleia.el ends here
