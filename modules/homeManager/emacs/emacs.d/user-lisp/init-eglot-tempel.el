;;; init-eglot-tempel.el --- init-eglot-tempel.el -*- lexical-binding: t -*-
;;; Commentary:
;; As of Eglot 1.24.31 (bundled with Emacs 31.1), it requires YASnippet
;; to claim itself supporting snippetSupport.
;; Language servers installed by the Nixpkgs package vscode-langservers-extracted,
;; such as vscode-json-language-server requires the client to support
;; snippetSupport, otherwise, no completion items will be returned.
;;; Code:

(declare-function eglot--snippet-expansion-fn "eglot")
(declare-function eglot-tempel-mode "eglot-tempel")

(with-eval-after-load 'eglot
  (if (not (fboundp #'eglot--snippet-expansion-fn))
      (warn "Integration of eglot-tempel needs eglot--snippet-expansion-fn to be bound")
    (eglot-tempel-mode 1)))

(provide 'init-eglot-tempel)
;;; init-eglot-tempel.el ends here
