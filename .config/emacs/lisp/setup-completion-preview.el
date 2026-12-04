;;; setup-completion-preview.el --- Inline completion preview -*- lexical-binding: t; -*-

(use-package completion-preview
  :defer t
  :hook ((prog-mode text-mode conf-mode) . completion-preview-mode)
  :preface
  (defun my/completion-preview-to-fido ()
    "Dismiss the inline preview and open our custom Fido minibuffer."
    (interactive)
    (completion-preview-active-mode -1)
    (completion-at-point))
  :config
  (keymap-set completion-preview-active-mode-map "<tab>" #'my/completion-preview-to-fido)
  (keymap-set completion-preview-active-mode-map "TAB" #'my/completion-preview-to-fido)
  (keymap-set completion-preview-active-mode-map "<return>" #'completion-preview-insert)
  (keymap-set completion-preview-active-mode-map "RET" #'completion-preview-insert))

(provide 'setup-completion-preview)
;;; setup-completion-preview.el ends here
