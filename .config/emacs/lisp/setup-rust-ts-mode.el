;;; setup-rust-ts-mode.el --- Tree-sitter Rust mode -*- lexical-binding: t; -*-

(use-package rust-ts-mode
  :defer t
  :mode ("\\.rs\\'" . rust-ts-mode))

(provide 'setup-rust-ts-mode)
;;; setup-rust-ts-mode.el ends here
