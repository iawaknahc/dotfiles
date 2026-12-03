;;; init-theme.el --- init-theme.el -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(defvar catppuccin-flavor)
(defvar catppuccin-italic-comments)
(defvar flash-face-attributes)
(declare-function catppuccin-color "catppuccin-theme")
(declare-function catppuccin-reload "catppuccin-theme")

;; See the comment on `org-clock-clocked-in-display'.
(setq frame-resize-pixelwise t)
;; Make the title bar and the scroll bar transparent,
;; and make them take the color of the background of the theme.
(setf (alist-get 'ns-transparent-titlebar (alist-get 'ns window-system-default-frame-alist)) t)

(defun my/enable-theme-functions--set-ns-appearance (theme)
  "Set ns-appearance according to THEME.

This makes the text color of the title bar readable.
Otherwise, it could be a dark color on a dark background."
  (let* ((background-mode (plist-get (get theme 'theme-properties) :background-mode))
         (background-mode-dark-p (eq background-mode 'dark))
         (background-color (color-name-to-rgb (face-background 'default nil t)))
         (background-color-dark-p (color-dark-p background-color))
         (dark-p (or background-mode-dark-p background-color-dark-p))
         (ns-appearance (if dark-p 'dark 'light)))
    ;; Set the frame parameters for future frames.
    (setf (alist-get 'ns-appearance (alist-get 'ns window-system-default-frame-alist)) ns-appearance)
    ;; Set the frame parameters for existing frames.
    (dolist (frame (frame-list))
      (when (eq (framep frame) 'ns)
        (set-frame-parameter frame 'ns-appearance ns-appearance)))))
(add-hook 'enable-theme-functions #'my/enable-theme-functions--set-ns-appearance)

(load-theme 'catppuccin :no-confirm)
(setq catppuccin-flavor 'mocha)
(setq catppuccin-italic-comments t)
(catppuccin-reload)

;; As of 2026-10-11, Catppuccin does not support the following faces.
(custom-set-faces
 `(diary ((t (:foreground ,(catppuccin-color 'yellow)))))
 `(holiday ((t (:background ,(catppuccin-color 'overlay0)))))
 `(calendar-today ((t (:box (:line-width (-1 . -1) :color ,(catppuccin-color 'red))))))
 ;; We make it inherit from region (the face used by region) to ensure syntax highlighting is preserved.
 `(show-paren-match-expression ((t (:background ,(catppuccin-color 'surface0) :extend unspecified :inherit region)))))
(setq flash-face-attributes `(:background ,(catppuccin-color 'red) :foreground ,(catppuccin-color 'text)))

(provide 'init-theme)
;;; init-theme.el ends here
