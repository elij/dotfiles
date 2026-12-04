;;; setup-frame.el --- Graphical frame layout -*- lexical-binding: t; -*-

(unless (eq system-type 'android)
  (use-package frame
    :preface
    (defun my/layout-new-frame (frame)
      "Configure symbol fonts and initial two-pane window layout for FRAME."
      (run-with-timer
       0.05 nil
       (lambda (f)
         (when (and (frame-live-p f)
                    (not (frame-parameter f 'parent-frame)))
           (with-selected-frame f
             (when (eq system-type 'darwin)
               (unless (frame-parameter f 'alpha-background)
                 (set-frame-parameter f 'alpha-background 0.7))
               (unless (frame-parameter f 'ns-alpha-elements)
                 (set-frame-parameter f 'ns-alpha-elements '(ns-alpha-all)))
               (set-fontset-font nil '(#x2610 . #x2612)
                                 (font-spec :family "Apple Symbols" :size 17) f)
               (set-fontset-font nil #x25a1
                                 (font-spec :family "Apple Symbols" :size 17) f))
             (delete-other-windows)
             (switch-to-buffer (get-buffer-create "*GNU Emacs*"))
             (when-let* ((graphic (display-graphic-p f))
                         (right-window (split-window-right)))
               (set-window-buffer right-window (get-buffer-create "*scratch*"))
               (balance-windows)))))
       frame))
    :custom
    (ns-right-alternate-modifier 'none)
    (use-default-font-for-symbols nil)
    :hook
    ((after-make-frame-functions . (lambda (f)
                                     (when (display-graphic-p f)
                                       (my/layout-new-frame f))))
     (window-setup . (lambda ()
                       (when (display-graphic-p)
                         (my/layout-new-frame (selected-frame))))))))

(provide 'setup-frame)
;;; setup-frame.el ends here
