;;; init-eglot.el --- init-eglot.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'cl-lib)

(defvar eglot--last-inserted-char)
(defvar eglot-code-action-indications)
(defvar eglot-code-action-indicator)
(defvar eglot-documentation-renderer)
(defvar eglot-server-programs)
(defvar eglot-stay-out-of)
(defvar eglot-workspace-configuration)
(defvar project-ignore-buffer-conditions)
(declare-function eglot-flymake-backend "eglot")
(declare-function eglot-managed-p "eglot")
(declare-function flymake-mode "flymake")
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

;; By default, Eglot replaces `flymake-diagnostic-functions' with its own backend,
;; which discards the other backends, such as `flymake-codespell'.
;; Stay out of Flymake, and add the backend of Eglot in `my/eglot-managed-mode-hook' instead.
(setq eglot-stay-out-of '(flymake))

(defun my/eglot-managed-mode-hook ()
  "Disable inlay hints and semantic tokens by default.

Add `eglot-flymake-backend' to `flymake-diagnostic-functions' while Eglot
manages the buffer, because Eglot stays out of Flymake.
See `eglot-stay-out-of'."
  (eglot-inlay-hints-mode -1)
  (eglot-semantic-tokens-mode -1)
  ;; It was used to enable inlay hint mode for in beancount-mode,
  ;; but the inlay hints may interfere with editing.
  (if (eglot-managed-p)
      (progn
        (add-hook 'flymake-diagnostic-functions #'eglot-flymake-backend nil t)
        ;; Same as what Eglot does when it does not stay out of Flymake.
        ;; It is fine if `flymake-mode' is already on: it starts a check with the backend added.
        (flymake-mode 1))
    (remove-hook 'flymake-diagnostic-functions #'eglot-flymake-backend t)))
(with-eval-after-load 'eglot
  (add-hook 'eglot-managed-mode-hook #'my/eglot-managed-mode-hook))

;; Answers to workspace/configuration requests, keyed by section.
(setq-default
 eglot-workspace-configuration
 '(
   ;; By default, Pyrefly does not emit diagnostics for files not explicitly listed in the configuration file.
   ;; By setting this flag, we can have Pyrefly work with its own default configuration file.
   ;; See https://pyrefly.org/en/docs/IDE/#pythonpyreflydisplaytypeerrors
   :python (:pyrefly (:displayTypeErrors "force-on"))))

(defun my/eglot-rass--resolve (contact interactive project)
  "Resolve CONTACT into a list of strings.

CONTACT is either a list of strings, or a function that returns one.
The function is called like `eglot' calls a function in
`eglot-server-programs': with INTERACTIVE, and also with PROJECT
if it accepts two arguments."
  (let* ((resolved (if (functionp contact)
                       (pcase (cdr (func-arity contact))
                         (1 (funcall contact interactive))
                         (_ (funcall contact interactive project)))
                     contact)))
    (unless (and (consp resolved) (seq-every-p #'stringp resolved))
      (error "Expected a non-empty list of strings, but got %S from %S" resolved contact))
    resolved))

(cl-defun my/eglot-rass--build (&key logic-class primary-contact secondary-contacts exclude-harper exclude-typos extra)
  "Build the rass contact from lists of strings.
See `my/eglot-rass' for LOGIC-CLASS, PRIMARY-CONTACT, SECONDARY-CONTACTS,
EXCLUDE-HARPER, EXCLUDE-TYPOS and EXTRA."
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

(cl-defun my/eglot-rass (&key logic-class primary-contact secondary-contacts exclude-harper exclude-typos extra)
  "Generate a contact.

LOGIC-CLASS should either be nil, or
a string of the qualified class name of the logic class.
If it is nil, no --logic-class flag is passed to rass.

PRIMARY-CONTACT should be a list of strings,
or a function that returns a list of strings.
The function takes the arguments of a function in `eglot-server-programs'.

SECONDARY-CONTACTS should be a list.
Each element takes the same form as PRIMARY-CONTACT.
They are placed after PRIMARY-CONTACT, and before harper-ls and typos-lsp.

If EXCLUDE-HARPER is non-nil, harper-ls is not included.

If EXCLUDE-TYPOS is non-nil, typos-lsp is not included.

If EXTRA is non-nil, it will be appended to the end of the contact.

If PRIMARY-CONTACT or any of SECONDARY-CONTACTS is a function,
return a function that `eglot-server-programs' accepts.
Otherwise, return a list."
  (if (or (functionp primary-contact)
          (seq-some #'functionp secondary-contacts))
      (lambda (interactive project)
        (my/eglot-rass
         :logic-class logic-class
         :primary-contact (my/eglot-rass--resolve primary-contact interactive project)
         :secondary-contacts (seq-map (lambda (contact)
                                        (my/eglot-rass--resolve contact interactive project))
                                      secondary-contacts)
         :exclude-harper exclude-harper
         :exclude-typos exclude-typos
         :extra extra))
    (my/eglot-rass--build
     :logic-class logic-class
     :primary-contact primary-contact
     :secondary-contacts secondary-contacts
     :exclude-harper exclude-harper
     :exclude-typos exclude-typos
     :extra extra)))

(defun my/eglot-beancount-language-server-contact (_interactive project)
  "Return a configuration for PROJECT."
  (let* (init-options)
    (when-let* ((_ project)
                (proj-root (project-root project))
                (main (expand-file-name "./main.beancount" proj-root))
                (_ (file-readable-p main)))
      (setq init-options `(:initializationOptions (:journal_file ,main))))
    (my/eglot-rass :primary-contact '("beancount-language-server" "--stdio") :exclude-harper t :extra init-options)))

(defun my/eglot-jdtls-contact (_interactive project)
  "Return a jdtls command with a -data workspace unique to PROJECT.

jdtls needs a writable workspace directory, which is locked by
the running instance.
Without -data, the jdtls launcher derives the workspace from
the basename of the working directory,
so two projects with the same directory name share one workspace.
Here the workspace is derived from the full path of the project root."
  (unless project
    (error "Cannot derive a jdtls workspace without a project"))
  (let* ((root (directory-file-name (expand-file-name (project-root project))))
         ;; The same cache directory as the jdtls launcher uses by default.
         (cache-dir (if (eq system-type 'darwin) "~/Library/Caches/jdtls" "~/.cache/jdtls"))
         (data (expand-file-name (concat "jdtls-" (secure-hash 'sha1 root)) cache-dir)))
    (list "jdtls" "-data" data)))

(defconst my/eglot-configurations
  `(
    (:major-modes
     (lua-ts-mode)
     :contact ,(my/eglot-rass
                :logic-class "my_rass.common.HarperLogicClass"
                :primary-contact '("emmylua_ls"))
     :root-markers (".emmyrc.json"))
    (:major-modes
     (beancount-ts-mode)
     :contact my/eglot-beancount-language-server-contact
     :eglot-stay-out-of (imenu))
    (:major-modes
     (go-ts-mode)
     :contact ,(my/eglot-rass
                :logic-class "my_rass.common.HarperLogicClass"
                :primary-contact '("gopls"))
     :format-buffer-in-before-save-hook t)
    (:major-modes
     (python-ts-mode)
     :contact ,(my/eglot-rass
                :logic-class "my_rass.common.HarperLogicClass"
                :primary-contact '("pyrefly" "lsp")
                :secondary-contacts '(("ty" "server") ("ruff" "server"))))
    (:major-modes
     (fish-mode)
     :contact ,(my/eglot-rass
                :primary-contact '("fish-lsp" "start")
                :exclude-harper t)
     :format-buffer-in-before-save-hook t)
    (:major-modes
     (nushell-ts-mode)
     :contact ,(my/eglot-rass
                :primary-contact '("nu" "--lsp")
                :exclude-harper t))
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
     :contact ,(my/eglot-rass
                :logic-class "my_rass.common.HarperLogicClass"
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
     :contact ,(my/eglot-rass
                :logic-class "my_rass.common.NixdLogicClass"
                :primary-contact '("nixd"))
     :format-buffer-in-before-save-hook t)
    (:major-modes
     (rust-ts-mode)
     :contact ,(my/eglot-rass
                :logic-class "my_rass.common.HarperLogicClass"
                :primary-contact '("rust-analyzer"))
     :format-buffer-in-before-save-hook t)
    (:major-modes
     (java-ts-mode)
     :contact ,(my/eglot-rass
                :logic-class "my_rass.common.HarperLogicClass"
                :primary-contact #'my/eglot-jdtls-contact))
    (:major-modes
     (zig-ts-mode)
     :contact ,(my/eglot-rass
                :logic-class "my_rass.common.HarperLogicClass"
                :primary-contact '("zls"))
     :format-buffer-in-before-save-hook t)
    (:major-modes
     (toml-ts-mode)
     :contact ,(my/eglot-rass
                :logic-class "my_rass.common.HarperLogicClass"
                :primary-contact '("tombi" "lsp"))
     :format-buffer-in-before-save-hook t)
    (:major-modes
     (fennel-mode)
     :contact ,(my/eglot-rass
                :primary-contact '("fennel-ls")
                :exclude-harper t))
    (:major-modes
     (yaml-ts-mode)
     :contact ,(my/eglot-rass
                :primary-contact '("yaml-language-server" "--stdio")
                :exclude-harper t))
    (:major-modes
     (json-ts-mode)
     :contact ,(my/eglot-rass
                :primary-contact '("vscode-json-language-server" "--stdio")
                :exclude-harper t))
    (:major-modes
     (css-ts-mode)
     :contact ,(my/eglot-rass
                :primary-contact '("vscode-css-language-server" "--stdio")
                :exclude-harper t))
    (:major-modes
     (markdown-ts-mode)
     :contact ,(my/eglot-rass
                :logic-class "my_rass.common.HarperLogicClass"
                :primary-contact '("rumdl" "server"))
     :format-buffer-in-before-save-hook t)
    (:major-modes
     ;; Git commit messages. See `git-commit-major-mode' in init-magit.el.
     ;; harper-ls has a dedicated language ID "gitcommit" for commit messages,
     ;; for example, the comment lines are not checked.
     ((git-commit-elisp-text-mode :language-id "gitcommit"))
     :contact ,(my/eglot-rass
                :logic-class "my_rass.common.HarperLogicClass"
                :primary-contact '("harper-ls" "--stdio")
                :exclude-harper t)))
  "A list of configurations.

Each configuration is a plist with the following properties:
- :major-modes a list.  Each element is either a major mode,
  or a list (MODE :language-id ID), as in `eglot-server-programs'.
- :contact See `eglot-server-programs'.
- :root-markers a list of root markers.
- :eglot-stay-out-of a list to be added to `eglot-stay-out-of' buffer-locally.
- :format-buffer-in-before-save-hook whether to run `eglot-format-buffer'
  in `before-save-hook'.

:major-modes and :contact are required, others are optional.")

(defun my/eglot--mode-symbol (spec)
  "Return the major mode of SPEC, an element of :major-modes.
SPEC is either a major mode, or a list (MODE :language-id ID)."
  (if (consp spec) (car spec) spec))

(setq eglot-server-programs nil)
(dolist (plist my/eglot-configurations)
  (let* ((major-modes (plist-get plist :major-modes))
         (contact (plist-get plist :contact))
         (stay-out-of (plist-get plist :eglot-stay-out-of))
         (format-buffer-in-before-save-hook (plist-get plist :format-buffer-in-before-save-hook)))

    ;; Teach eglot how to launch the LSP server.
    (push (cons major-modes contact) eglot-server-programs)

    (dolist (spec major-modes)
      (let* ((major-mode-hook (intern (format "%S-hook" (my/eglot--mode-symbol spec)))))
        (add-hook major-mode-hook (lambda ()
                                    ;; Respect :eglot-stay-out-of
                                    (when stay-out-of
                                      (setq-local eglot-stay-out-of (append stay-out-of eglot-stay-out-of)))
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
                                       (derived-mode-p (seq-map #'my/eglot--mode-symbol major-modes))))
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

(defun my/eglot-capf-fix-company-prefix-length (result)
  "Correct :company-prefix-length in RESULT of `eglot-completion-at-point'.

Eglot sets it to t whenever the character before the symbol is a trigger
character of the server, even if the user did not just type it.

Here are the steps to reproduce the issue:
1. Open a Lua buffer.
2. Assume the buffer has Eglot enabled, and emmylua_ls is the LSP server.
   emmylua_ls has SPC as a completion trigger character.
3. Go to a top-level function.
4. In the function body, open a new line.
   The line should now have 2 spaces before point.
5. Type \"if\".
6. See 1 completion candidate \"if\".
7. Hit backspace twice.
   We are back to Step 4.
8. Type \"if\" again.
9. See a lot of completion candidates irrelevant to \"if\".

Eglot tracks what the user just typed in `eglot--last-inserted-char',
but ignores it when computing :company-prefix-length.

In the fix, we check the following:
1. beg is equal to end.
   This means the symbol is empty.
2. The character before the symbol was not inserted by the last command.
3. Eglot did set :company-prefix-length to t (the bug).
If all of the above hold, we reset :company-prefix-length to nil."
  (pcase result
    (`(,beg ,end ,table . ,plist)
     (if (and (= beg end)
              (plist-get plist :company-prefix-length)
              (not (eq (char-before beg) eglot--last-inserted-char)))
         `(,beg ,end ,table ,@(plist-put (copy-sequence plist) :company-prefix-length nil))
       result))
    (_ result)))

(with-eval-after-load 'eglot
  (advice-add 'eglot-completion-at-point :filter-return #'my/eglot-capf-fix-company-prefix-length))

;; Hide unwanted buffers.
(with-eval-after-load 'project
  (add-to-list 'project-ignore-buffer-conditions (rx string-start "*EGLOT ")))

(provide 'init-eglot)
;;; init-eglot.el ends here
