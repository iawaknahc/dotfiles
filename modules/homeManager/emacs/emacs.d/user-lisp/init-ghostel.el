;;; init-ghostel.el --- init-ghostel.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'cl-lib)

(defvar ghostel-mode-map)
(declare-function ghostel-buffer-name-by-title "ghostel")
(declare-function text-property-search-backward "text-property-search")

;;;; Custom commands
(defun my/text-property-search-backward (property &optional value predicate not-current)
  "Call `text-property-search-backward' and return point.
PROPERTY, VALUE, PREDICATE and NOT-CURRENT are passed to it."
  (when (text-property-search-backward property value predicate not-current)
    (point)))

(defun my/text-property-search-forward (property &optional value predicate not-current)
  "Call `text-property-search-forward' and return point.
PROPERTY, VALUE, PREDICATE and NOT-CURRENT are passed to it."
  (when (text-property-search-forward property value predicate not-current)
    (point)))

(defun my/ghostel-select-previous-output ()
  "Mark the previous output.

Point is placed at the beginning of the output."
  (interactive)
  (let* ((bounds
          (save-mark-and-excursion
            (cl-block loop
              (while t
                (if-let* ((start-from-here (my/text-property-search-backward 'ghostel-prompt nil nil t))
                          (input-prev-start (my/text-property-search-backward 'ghostel-input))
                          (input-prev-end (my/text-property-search-forward 'ghostel-input))
                          (output-prev-start (1+ input-prev-end))
                          (prompt-next-end (my/text-property-search-forward 'ghostel-prompt))
                          (prompt-next-start (my/text-property-search-backward 'ghostel-prompt))
                          (output-prev-end (1- prompt-next-start)))
                    (progn
                      (unless (eql output-prev-start prompt-next-start)
                        (cl-return-from loop (cons output-prev-start output-prev-end))))
                  (cl-return-from loop nil)))))))
    (if bounds
        (progn
          (goto-char (car bounds))
          (push-mark (cdr bounds) nil t))
      (error "No more previous output regions"))))

(defun my/ghostel-select-next-output ()
  "Mark the next output.

Point is placed at the end of the output."
  (interactive)
  (let* ((bounds
          (save-mark-and-excursion
            (cl-block loop
              (while t
                (if-let* ((start-from-here (my/text-property-search-forward 'ghostel-prompt nil nil t))
                          (input-prev-end (my/text-property-search-forward 'ghostel-input))
                          (output-prev-start (1+ input-prev-end))
                          (prompt-next-end (my/text-property-search-forward 'ghostel-prompt))
                          (prompt-next-start (my/text-property-search-backward 'ghostel-prompt))
                          (output-prev-end (1- prompt-next-start)))
                    (progn
                      (unless (eql output-prev-start prompt-next-start)
                        (cl-return-from loop (cons output-prev-start output-prev-end))))
                  (cl-return-from loop nil)))))))
    (if bounds
        (progn
          (goto-char (cdr bounds))
          (push-mark (car bounds) nil t))
      (error "No more next output regions"))))

;;;; Keymap
(with-eval-after-load 'ghostel
  (keymap-set ghostel-mode-map "C-c <up>" #'my/ghostel-select-previous-output)
  (keymap-set ghostel-mode-map "C-c <down>" #'my/ghostel-select-next-output))

(defvar-keymap my/ghostel-output-repeat-map
  :doc "Repeat map for selecting the next or previous output.
The commands are `my/ghostel-select-next-output' and
`my/ghostel-select-previous-output'."
  :repeat t
  "<up>"   #'my/ghostel-select-previous-output
  "<down>" #'my/ghostel-select-next-output)

;;;; Options
(setq-default
 ;; Render CJK glyphs at natural size.
 ;; See https://github.com/dakra/ghostel/issues/298
 ghostel-glyph-scale-floor 1.0)

;; Use fish as the interactive shell.
(setopt ghostel-macos-login-shell nil)
(setopt ghostel-shell (list "~/.nix-profile/bin/fish" "--login" "--interactive"))

;; Name buffer by title reported by the shell.
;; The default implementation of fish shell is fish_title.
;; 1. When there is an SSH connection, the remote host is returned.
;; 2. When there is running command, the running command and the working directory are returned.
;; 3. Otherwise the working directory is returned.
;; See https://github.com/fish-shell/fish-shell/blob/4.9.3/share/functions/fish_title.fish#L1
(setopt ghostel-buffer-name-function #'ghostel-buffer-name-by-title)
;; Just show the buffer name.
(setopt ghostel-buffer-identification-format "%b")
;; We do shell integration manually in Nix.
;; See ../../default.nix
(setopt ghostel-shell-integration nil)
;; When `ghostel-tramp-shell-integration' is non-nil,
;; the terminfo will be installed in the home directory of the remote host.
;; Since ghostel 0.60.0, the shell integration script will be pushed to ~/.local/share/ghostel
;; on the remote host, and be sourced in the remote shell.
;; See https://github.com/dakra/ghostel/blob/v0.60.0/CHANGELOG.md#0600--2026-10-29
(setopt ghostel-tramp-shell-integration t)
;; Set GHOSTEL_SSH_INSTALL_TERMINFO to 1
;; When GHOSTEL_SSH_INSTALL_TERMINFO is 1, ssh is shadowed by a shell function
;; in the shell integration script.
;; For example, see https://github.com/dakra/ghostel/blob/v0.59.0/etc/shell/ghostel.fish#L77
(setopt ghostel-ssh-install-terminfo t)

(provide 'init-ghostel)
;;; init-ghostel.el ends here
