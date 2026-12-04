;;; setup-consult.el --- Consult commands -*- lexical-binding: t; -*-

(use-package consult
  :defer t
  :init
  (keymap-global-set "M-y" #'consult-yank-pop))

(provide 'setup-consult)
;;; setup-consult.el ends here
