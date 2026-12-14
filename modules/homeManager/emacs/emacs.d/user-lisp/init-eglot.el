;;; init-eglot.el --- init-eglot.el -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(require 'cl-lib)

(defvar eglot-code-action-indications)
(defvar eglot-code-action-indicator)
(defvar eglot-documentation-renderer)
(defvar eglot-server-programs)
(declare-function eglot-format-buffer "eglot")
(declare-function eglot-inlay-hints-mode "eglot")
(declare-function eglot-semantic-tokens-mode "eglot")
(declare-function markdown-ts-view-mode "markdown-ts-mode")
(declare-function project-root "project")

;; In beancount file, beancount-language-server reported aligned balance as inlay hint.
;; The default face has :height 0.8 which breaks the alignment.
;; Therefore, we reset the face to have unspecified :height.
(custom-set-faces
 '(eglot-inlay-hint-face ((t (:inherit shadow)))))

;; The default is a light bulb emoji, which causes
;; the text to flicker when point lands on the line.
;; So we set it to a printable ASCII character.
;; "A" stands for action.
(setq eglot-code-action-indicator "A")
;; Reserve the margin for features that can only write to the margin.
(setq eglot-code-action-indications '(eldoc-hint mode-line))
(setq eglot-documentation-renderer #'markdown-ts-view-mode)

(defun my/eglot-managed-mode-hook ()
  "Disable inlay hints and semantic tokens by default."
  (eglot-inlay-hints-mode -1)
  (eglot-semantic-tokens-mode -1)
  ;; It was used to enable inlay hint mode for in beancount-mode,
  ;; but the inlay hints may interfere with editing.
  )
(with-eval-after-load 'eglot
  (add-hook 'eglot-managed-mode-hook #'my/eglot-managed-mode-hook))

(cl-defun my/eglot-rass (&key logic-class primary-contact secondary-contacts exclude-harper exclude-typos extra)
  "Generate a contact.

LOGIC-CLASS should either be nil, or
a string of the qualified class name of the logic class.
If it is nil, no --logic-class flag is passed to rass.

PRIMARY-CONTACT should be a list of strings.

SECONDARY-CONTACTS should be a list of lists of strings.
They are placed after PRIMARY-CONTACT, and before harper-ls and typos-lsp.

If EXCLUDE-HARPER is non-nil, harper-ls is not included.

If EXCLUDE-TYPOS is non-nil, typos-lsp is not included.

If EXTRA is non-nil, it will be appended to the end of the contact."
  (let* ((contact (list "rass")))
    (when logic-class
      (setq contact (append contact (list "--logic-class" logic-class))))
    (setq contact (append contact (list "--") primary-contact nil))
    (dolist (secondary-contact secondary-contacts)
      (setq contact (append contact (list "--") secondary-contact nil)))
    (unless exclude-harper
      (setq contact (append contact (list "--" "harper-ls" "--stdio"))))
    (unless exclude-typos
      (setq contact (append contact (list "--" "typos-lsp"))))
    (when extra
      (setq contact (append contact extra nil)))
    contact))

(defun my/eglot-beancount-language-server-contact (_interactive project)
  "Return a configuration for PROJECT."
  (let* (init-options)
    (when-let* ((_ project)
                (proj-root (project-root project))
                (main (expand-file-name "./main.beancount" proj-root))
                (_ (file-readable-p main)))
      (setq init-options `(:initializationOptions (:journal_file ,main))))
    (my/eglot-rass :primary-contact '("beancount-language-server" "--stdio") :exclude-harper t :extra init-options)))

(defconst my/eglot-configurations
  `(
    (:major-modes
     (lua-ts-mode)
     :contact ,(my/eglot-rass :logic-class "my_rass.common.HarperLogicClass" :primary-contact '("emmylua_ls"))
     :root-markers (".emmyrc.json"))
    (:major-modes
     (beancount-ts-mode)
     :contact my/eglot-beancount-language-server-contact
     :eglot-stay-out-of (imenu))
    (:major-modes
     (go-ts-mode)
     :contact ,(my/eglot-rass :logic-class "my_rass.common.HarperLogicClass" :primary-contact '("gopls"))
     :format-buffer-in-before-save-hook t)
    (:major-modes
     (python-ts-mode)
     :contact ,(my/eglot-rass :logic-class "my_rass.common.HarperLogicClass"
                              :primary-contact '("pyrefly" "lsp")
                              :secondary-contacts '(("ty" "server") ("ruff" "server"))))
    (:major-modes
     (fish-mode)
     :contact ,(my/eglot-rass :primary-contact '("fish-lsp" "start") :exclude-harper t)
     :format-buffer-in-before-save-hook t)
    (:major-modes
     (nushell-ts-mode)
     :contact ,(my/eglot-rass :primary-contact '("nu" "--lsp") :exclude-harper t))
    (:major-modes
     (typescript-ts-mode js-ts-mode)
     ;; tsc supports pull diagnostics only.
     ;; Eglot has support for pull diagnostics since 1.20
     ;; See https://github.com/emacs-mirror/emacs/blob/emacs-31.0.91/etc/EGLOT-NEWS#L137
     ;;
     ;; When rass is used, it becomes broken.
     ;; I guess rass needs to support pull diagnostics as well.
     :contact ("tsc" "--lsp" "--stdio"))
    (:major-modes
     (html-ts-mode mhtml-ts-mode)
     :contact ,(my/eglot-rass :logic-class "my_rass.common.HarperLogicClass"
                              :primary-contact '("vscode-html-language-server" "--stdio")))
    (:major-modes
     (nix-ts-mode)
     ;; We no longer use https://github.com/oxalica/nil because
     ;; on 2026-12-09, a bug was discovered.
     ;; 1. nixd advertises save but does not handle textDocument/didSave.
     ;;    See https://github.com/nix-community/nixd/blob/2.9.5/nixd/lib/Controller/LifeTime.cpp#L96
     ;;    See https://github.com/nix-community/nixd/blob/2.9.5/nixd/lib/Controller/Support.cpp#L80-L86
     ;; 2. rass is buggy that it sends textDocument/didSave to all servers, not just the one who
     ;;    advertised save.
     ;;    See https://github.com/joaotavora/rassumfrassum/blob/v0.3.5/src/rassumfrassum/frassum.py#L298-L305
     ;; 3. nil, upon receiving the notification, will crash.
     ;;    nil does not handle textDocument/didSave, and the default handler of async-lsp breaks the main loop.
     ;;    See https://github.com/oxalica/async-lsp/blob/v0.2.4/src/router.rs#L64-L73
     ;;    See https://github.com/oxalica/nil/blob/2026-07-23/crates/nil/src/main.rs#L112-L113
     ;; 4. rass will crash because it does not know how to handle the crash of nil.
     ;;    See https://github.com/joaotavora/rassumfrassum/blob/v0.3.5/src/rassumfrassum/rassum.py#L586-L589
     ;;    See https://github.com/joaotavora/rassumfrassum/blob/v0.3.5/src/rassumfrassum/rassum.py#L717-L719
     ;; 5. It was observed that Eglot exited in Emacs.
     ;;
     ;; By not using nil, the problem was worked around.
     :contact ,(my/eglot-rass :logic-class "my_rass.common.NixdLogicClass" :primary-contact '("nixd"))
     :format-buffer-in-before-save-hook t))
  "A list of configurations.

Each configuration is a plist with the following properties:
- :major-modes a list of major modes.
- :contact See `eglot-server-programs'.
- :root-markers a list of root markers.
- :eglot-stay-out-of `eglot-stay-out-of' to be set as buffer-local variable.
- :format-buffer-in-before-save-hook whether to run `eglot-format-buffer'
  in `before-save-hook'.

:major-modes and :contact are required, others are optional.")

(setq eglot-server-programs nil)
(dolist (plist my/eglot-configurations)
  (let* ((major-modes (plist-get plist :major-modes))
         (contact (plist-get plist :contact))
         (stay-out-of (plist-get plist :eglot-stay-out-of))
         (format-buffer-in-before-save-hook (plist-get plist :format-buffer-in-before-save-hook)))

    ;; Teach eglot how to launch the LSP server.
    (push (cons major-modes contact) eglot-server-programs)

    (dolist (major-mode major-modes)
      (let* ((major-mode-hook (intern (format "%S-hook" major-mode))))
        (add-hook major-mode-hook (lambda ()
                                    ;; Respect :eglot-stay-out-of
                                    (when stay-out-of
                                      (setq-local eglot-stay-out-of stay-out-of))
                                    ;; Respect :format-buffer-in-before-save-hook
                                    (when format-buffer-in-before-save-hook
                                      (add-hook 'before-save-hook #'eglot-format-buffer nil t))
                                    ;; Auto-start eglot.
                                    (eglot-ensure)))))))

(defun my/eglot-project-root-marker (dir)
  "Search upward from DIR to find a directory with a root marker.

The root markers are defined in `my/eglot-configurations'."
  (when-let* (
              ;; `eglot-lsp-context' is bound to non-nil when `project-current' is invoked by eglot
              ;; to find a suitable root for launching a LSP server.
              (_ (bound-and-true-p eglot-lsp-context))
              ;; See if the current major mode has any markers defined.
              (markers (plist-get (seq-find
                                   (lambda (plist)
                                     (let* ((major-modes (plist-get plist :major-modes)))
                                       (derived-mode-p major-modes)))
                                   my/eglot-configurations)
                                  :root-markers))
              ;; Search upward from DIR to find a directory containing one of the markers.
              (root (locate-dominating-file
                     dir
                     (lambda (dir)
                       (seq-some (lambda (marker)
                                   (file-readable-p (expand-file-name marker dir)))
                                 markers)))))
    ;; transient is a special kind of project instance.
    ;; See `project-current' for details.
    (cons 'transient root)))
(with-eval-after-load 'project
  (add-hook 'project-find-functions #'my/eglot-project-root-marker))

(provide 'init-eglot)
;;; init-eglot.el ends here
