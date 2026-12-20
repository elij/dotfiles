;;; setup-lambda-line.el --- Lambda line configuration -*- lexical-binding: t; -*-

(use-package lambda-line
  :vc (:url "https://codeberg.org/Lambda-Emacs/lambda-line" :rev :newest)
  :config
  (lambda-line-mode)
  :demand t)

(provide 'setup-lambda-line)
;;; setup-lambda-line.el ends here
