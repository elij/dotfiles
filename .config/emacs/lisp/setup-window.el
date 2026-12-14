;;; setup-window.el --- Window margins, splits, and theme-derived faces -*- lexical-binding: t; -*-

(use-package window
  :custom
  (split-height-threshold nil)
  (split-width-threshold 180)
  :config
  (when (display-graphic-p)
    (setq-default top-margin-width 2
                  bottom-margin-height 2
                  left-margin-width 2
                  right-margin-width 2)
    (unless noninteractive
      (set-window-buffer nil (current-buffer)))
    (with-eval-after-load 'setup-emacs
      (let ((bg-colour (face-attribute 'default :background nil t))
            (fg-colour (face-attribute 'default :foreground nil t))
            (inactive-bg (face-attribute 'mode-line-inactive :background nil t)))
        (when (stringp bg-colour)
          (set-face-attribute 'fringe nil :background bg-colour))
        (when (and (> emacs-major-version 31)
                   (stringp inactive-bg)
                   (stringp fg-colour))
          (set-face-attribute 'header-line nil
                              :height 110
                              :background inactive-bg
                              :foreground fg-colour
                              :box `(:line-width 8 :color ,inactive-bg :style nil)
                              :underline `(:color ,inactive-bg :position t)))))))

(provide 'setup-window)
;;; setup-window.el ends here
