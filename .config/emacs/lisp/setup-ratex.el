;;; setup-ratex.el --- RaTeX math previews -*- lexical-binding: t; -*-

(when (display-graphic-p)
  (use-package ratex
    :vc (:url "https://github.com/elij/ratex.el")
    :defer t
    :preface
    (defun my/ratex-setup-gptel ()
      (add-hook 'gptel-post-response-functions
                (lambda (_beg _end)
                  (when (bound-and-true-p ratex-mode)
                    (ratex-refresh-previews)))
                nil t))
    :hook
    ((markdown-mode markdown-ts-mode) . ratex-mode)
    (gptel-mode . my/ratex-setup-gptel)))

(provide 'setup-ratex)
;;; setup-ratex.el ends here
