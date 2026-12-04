;;; setup-files.el --- Backups, auto-saves, and file hooks -*- lexical-binding: t; -*-

(use-package files
  :preface
  (defconst my/backup-dir
    (let ((dir (file-name-as-directory
                (expand-file-name "backup" user-emacs-directory))))
      (unless (file-directory-p dir)
        (make-directory dir t))
      dir))

  (defun my/markdown-gptel-mode-switch ()
    "Switch to `gptel-mode' if a file-local `gptel-model' variable exists."
    (when (local-variable-p 'gptel-model)
      (let ((saved-tools (when (local-variable-p 'gptel--tool-names)
                           gptel--tool-names)))
        (when saved-tools
          (setq-local gptel--tool-names nil))
        (gptel-mode)
        (when saved-tools
          (setq-local gptel--tool-names saved-tools)
          (when (fboundp 'gptel--restore-state)
            (ignore-errors (gptel--restore-state)))))))
  :custom
  (backup-directory-alist `(("." . ,my/backup-dir)))
  (backup-by-copying t)
  (version-control t)
  (delete-old-versions t)
  (kept-new-versions 20)
  (kept-old-versions 5)
  (auto-save-file-name-transforms `((".*" ,my/backup-dir t)))
  :hook
  (hack-local-variables . my/markdown-gptel-mode-switch))

(provide 'setup-files)
;;; setup-files.el ends here
