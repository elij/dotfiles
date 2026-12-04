;;; setup-tab-line.el --- Tab line styling -*- lexical-binding: t; -*-

(use-package tab-line
  :defer t
  :custom
  (tab-line-close-button-show nil)
  :config
  (global-tab-line-mode -1)
  (setq tab-line-tab-name-format-function
        (lambda (tab &optional tabs)
          (concat "  " (tab-line-tab-name-buffer tab tabs) "  ")))
  (dolist (face '(tab-line tab-line-tab tab-line-tab-inactive))
    (when-let* ((bg (face-background face nil t)))
      (set-face-attribute face nil :box `(:line-width 6 :color ,bg :style nil)))))

(provide 'setup-tab-line)
;;; setup-tab-line.el ends here
