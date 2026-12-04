;;; early-init.el --- Early initialisation -*- lexical-binding: t; -*-

;; Defer garbage collection and file-name handler regex matching during startup.
(defvar my/saved-file-name-handler-alist file-name-handler-alist)
(setq gc-cons-threshold most-positive-fixnum
      gc-cons-percentage 0.6
      file-name-handler-alist nil)

(add-hook 'emacs-startup-hook
          (lambda ()
            (setq file-name-handler-alist
                  (delete-dups
                   (append file-name-handler-alist
                           my/saved-file-name-handler-alist))
                  gc-cons-threshold (* 16 1024 1024)
                  gc-cons-percentage 0.1)))

;; Use precompiled package autoloads instead of scanning elpa/ at every launch.
(setq package-quickstart t
      frame-inhibit-implied-resize t
      read-process-output-max (* 1024 1024))

(if (eq system-type 'android)
    (let ((termux-bin "/data/data/com.termux/files/usr/bin")
          (termux-lib "/data/data/com.termux/files/usr/lib")
          (current-path (getenv "PATH"))
          (current-ld (getenv "LD_LIBRARY_PATH")))
      (setenv "PATH"
              (if (and current-path (not (string-empty-p current-path)))
                  (concat termux-bin ":" current-path)
                termux-bin))
      (setenv "LD_LIBRARY_PATH"
              (if (and current-ld (not (string-empty-p current-ld)))
                  (concat termux-lib ":" current-ld)
                termux-lib))
      (add-to-list 'exec-path termux-bin))

  (setq menu-bar-mode nil
        tool-bar-mode nil
        scroll-bar-mode nil
        frame-background-mode 'dark)

  (dolist (param '((menu-bar-lines . 0)
                   (tool-bar-lines . 0)
                   (vertical-scroll-bars . nil)
                   (font . "Iosevka Fixed-13")
                   (width . 200)
                   (height . 60)))
    (push param default-frame-alist))

  (when (eq system-type 'darwin)
    (dolist (param '((ns-transparent-titlebar . t)
                     (alpha-background . 0.7)
                     (ns-alpha-elements . (ns-alpha-all))))
      (push param default-frame-alist))))

(provide 'early-init)
;;; early-init.el ends here
