;;; setup-emacs.el --- Core Emacs defaults and theme -*- lexical-binding: t; -*-

(use-package emacs
  :custom
  (jit-lock-defer-time 0.25)
  (bidi-display-reordering nil)
  (bidi-paragraph-direction 'left-to-right)
  (long-line-threshold 5000)
  (system-time-locale "en_GB.UTF-8")
  (indent-tabs-mode nil)
  (tab-width 4)
  (standard-indent 4)
  :config
  (unless (memq 'tango-dark custom-enabled-themes)
    (load-theme 'tango-dark t))

  (when (display-graphic-p)
    (let ((bg-active (face-background 'mode-line nil t))
          (bg-inactive (face-background 'mode-line-inactive nil t)))
      (when (stringp bg-active)
        (set-face-attribute 'mode-line nil
                            :box `(:line-width 6 :color ,bg-active :style nil)))
      (when (stringp bg-inactive)
        (set-face-attribute 'mode-line-inactive nil
                            :box `(:line-width 6 :color ,bg-inactive :style nil))))))

(provide 'setup-emacs)
;;; setup-emacs.el ends here
