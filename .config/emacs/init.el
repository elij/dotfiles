;;; init.el --- Main initialisation -*- lexical-binding: t; -*-

(when (eq system-type 'android)
  (setq-default with-editor-emacsclient-executable
                (expand-file-name
                 (or (bound-and-true-p emacsclient-program-name)
                     "libemacsclient.so")
                 exec-directory))
  (tool-bar-mode 1)
  (modifier-bar-mode 1)
  (define-key secondary-tool-bar-map [spacer]
              `(menu-item "" ignore :image
                          ,(create-image (format "/* XPM */\nstatic char *s[]={\"60 1 1 1\",\" c None\",\"%60s\"};" "")
                                         'xpm t)))
  (add-to-list 'default-frame-alist '(tool-bar-position . bottom))
  (set-frame-parameter nil 'tool-bar-position 'bottom)
  (setq tool-bar-button-margin 32
        auto-resize-tool-bars t))

;; Configure package.el lazily so startup never pulls in package.el or network code.
(with-eval-after-load 'package
  (add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t))

;; Load only use-package-core (skipping bind-key, diminish, delight, and ensure).
(require 'use-package-core)

;; Load Custom settings once before setup-*.el modules run.
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(when (file-exists-p custom-file)
  (load custom-file 'noerror 'nomessage))

(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

(dolist (file (directory-files (expand-file-name "lisp" user-emacs-directory)
                               t "^setup-.*\\.el\\'"))
  (require (intern (file-name-base file))))

(put 'erase-buffer 'disabled nil)

(provide 'init)
;;; init.el ends here
