;;; setup-minibuffer.el --- Minibuffer completion settings -*- lexical-binding: t; -*-

(use-package minibuffer
  :preface
  (defun my/completion-in-region-minibuffer (start end collection &optional predicate)
    "Divert `completion-at-point' to the minibuffer, respecting Eglot/LSP metadata."
    (let* ((initial (buffer-substring-no-properties start end))
           (exit-func (plist-get completion-extra-properties :exit-function))
           (result (completing-read "Complete: " collection predicate t initial)))
      (when result
        (delete-region start end)
        (insert result)
        (when exit-func
          (funcall exit-func result 'finished))
        t)))

  (defun my/enable-minibuffer-extras ()
    "Lazily enable minibuffer helper modes on first minibuffer use."
    (remove-hook 'minibuffer-setup-hook #'my/enable-minibuffer-extras)
    (minibuffer-depth-indicate-mode 1)
    (minibuffer-electric-default-mode 1)
    (minibuf-eldef-setup-minibuffer))

  :hook
  ((minibuffer-setup . cursor-intangible-mode)
   (minibuffer-setup . my/enable-minibuffer-extras))
  :custom
  (tab-always-indent 'complete)
  (enable-recursive-minibuffers t)
  (read-buffer-completion-ignore-case t)
  (read-file-name-completion-ignore-case t)
  (minibuffer-prompt-properties
   '(read-only t intangible t cursor-intangible t face minibuffer-prompt))
  :config
  (setq completion-in-region-function #'my/completion-in-region-minibuffer))

(provide 'setup-minibuffer)
;;; setup-minibuffer.el ends here
