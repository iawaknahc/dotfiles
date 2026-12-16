;;; init-theme.el --- init-theme.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(defvar flash-face-attributes)

;; See the comment on `org-clock-clocked-in-display'.
(setq frame-resize-pixelwise t)
;; Make the title bar and the scroll bar transparent,
;; and make them take the color of the background of the theme.
(setf (alist-get 'ns-transparent-titlebar (alist-get 'ns window-system-default-frame-alist)) t)

(defun my/theme--set-ns-appearance (&rest _)
  "Set ns-appearance according to the current theme.

This makes the text color of the title bar readable.
Otherwise, it could be a dark color on a dark background."
  (let* ((theme (car custom-enabled-themes))
         (background-mode (and theme (plist-get (get theme 'theme-properties) :background-mode)))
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
(add-hook 'enable-theme-functions #'my/theme--set-ns-appearance)
(add-hook 'disable-theme-functions #'my/theme--set-ns-appearance)

(defun my/theme--set-flash-face-attributes (&rest _)
  "Set `flash-face-attributes'."
  (setq flash-face-attributes
        `(:background
          ,(face-foreground 'error nil t)
          :foreground
          ,(face-foreground 'default nil t))))
(add-hook 'enable-theme-functions #'my/theme--set-flash-face-attributes)
(add-hook 'disable-theme-functions #'my/theme--set-flash-face-attributes)

(load-theme 'modus-catppuccin-mocha t)

(provide 'init-theme)
;;; init-theme.el ends here
