;;; setup-tool-bar.el --- Tool bar and modifier bar configuration -*- lexical-binding: t; -*-

(require 'cl-lib)

(use-package tool-bar
  :if (eq system-type 'android)
  :custom
  (tool-bar-button-margin 32)
  (tool-bar-button-relief 0)
  (auto-resize-tool-bars t)
  :preface
  (defun modifier-bar-available-p (&rest _)
    "Return t so modifier bar buttons remain clickable for toggle actions."
    t)

  (defun my/parse-pbm-file (file)
    "Parse P4 binary PBM FILE and return (WIDTH HEIGHT BITMAP-ROWS)."
    (with-temp-buffer
      (set-buffer-multibyte nil)
      (insert-file-contents-literally file)
      (goto-char (point-min))
      (forward-line 1)
      (while (looking-at "^#")
        (forward-line 1))
      (re-search-forward "\\([0-9]+\\)[ \t\r\n]+\\([0-9]+\\)[ \t\r\n]+")
      (let* ((width (string-to-number (match-string 1)))
             (height (string-to-number (match-string 2)))
             (bytes (string-to-list (buffer-substring-no-properties (point) (point-max))))
             (row-bytes-len (/ (+ width 7) 8))
             rows)
        (dotimes (r height)
          (let ((r-bytes (cl-subseq bytes (* r row-bytes-len) (* (1+ r) row-bytes-len)))
                (row-bits (make-vector width nil)))
            (dotimes (c width)
              (let* ((byte-idx (/ c 8))
                     (bit-idx (- 7 (% c 8)))
                     (b (nth byte-idx r-bytes)))
                (aset row-bits c (> (logand b (ash 1 bit-idx)) 0))))
            (push row-bits rows)))
        (list width height (nreverse rows)))))

  (defun my/make-modifier-xpm (file &optional red-outline-p)
    "Generate an XPM string from PBM FILE.
When RED-OUTLINE-P is non-nil, draw a 2-pixel red border around the icon."
    (let* ((pbm-data (my/parse-pbm-file file))
           (w (nth 0 pbm-data))
           (h (nth 1 pbm-data))
           (rows (nth 2 pbm-data))
           (border-width 2)
           (pad 3)
           (out-w (+ w (* 2 pad)))
           (out-h (+ h (* 2 pad)))
           (fg-color (or (face-foreground 'tool-bar nil t) "black"))
           (header (format "/* XPM */\nstatic char *img[] = {\n\"%d %d 3 1\",\n\"  c None\",\n\". c %s\",\n\"# c red\",\n"
                           out-w out-h fg-color))
           (lines nil))
      (dotimes (r out-h)
        (let ((line-chars (make-string out-w ?\s)))
          (dotimes (c out-w)
            (let* ((is-corner (or (and (= r 0) (or (= c 0) (= c (1- out-w))))
                                  (and (= r (1- out-h)) (or (= c 0) (= c (1- out-w))))))
                   (is-border (and red-outline-p
                                   (not is-corner)
                                   (or (< r border-width)
                                       (>= r (- out-h border-width))
                                       (< c border-width)
                                       (>= c (- out-w border-width))))))
              (if is-border
                  (aset line-chars c ?#)
                (let ((orig-r (- r pad))
                      (orig-c (- c pad)))
                  (when (and (>= orig-r 0) (< orig-r h)
                             (>= orig-c 0) (< orig-c w))
                    (when (aref (nth orig-r rows) orig-c)
                      (aset line-chars c ?.)))))))
          (push (format "\"%s\",\n" line-chars) lines)))
      (concat header (apply #'concat (nreverse lines)) "};\n")))

  (defvar my/modifier-bar-images nil
    "Cached image vectors for modifier bar buttons: (KEY . [SEL UNSEL SEL UNSEL]).")

  (defun my/modifier-bar-init-images ()
    "Initialize cached image vectors for modifier bar buttons."
    (setq my/modifier-bar-images nil)
    (let ((key-icon-alist '((control . "ctrl")
                            (shift   . "shift")
                            (meta    . "meta")
                            (alt     . "alt")
                            (super   . "super")
                            (hyper   . "hyper"))))
      (dolist (pair key-icon-alist)
        (let* ((key (car pair))
               (icon (cdr pair))
               (file (format "/assets/etc/images/%s.pbm" icon))
               (sel (create-image (my/make-modifier-xpm file t) 'xpm t))
               (unsel (create-image (my/make-modifier-xpm file nil) 'xpm t)))
          (push (cons key (vector sel unsel sel unsel)) my/modifier-bar-images)))))

  (defun my/modifier-bar-setup-toggle-buttons (&rest _)
    "Configure modifier bar buttons with toggle appearance, red outline, and centring."
    (setq tool-bar-button-relief 0)
    (when (and (boundp 'secondary-tool-bar-map)
               (keymapp secondary-tool-bar-map))
      (define-key secondary-tool-bar-map [spacer]
        `(menu-item "" ignore :image
                    ,(create-image (format "/* XPM */\nstatic char *s[]={\"60 1 1 1\",\" c None\",\"%60s\"};" "")
                                   'xpm t)))
      (unless my/modifier-bar-images
        (my/modifier-bar-init-images))
      (dolist (key '(control meta shift super alt hyper))
        (let ((item (assq key (cdr secondary-tool-bar-map)))
              (imgs (alist-get key my/modifier-bar-images)))
          (when item
            (let ((img-cell (cdr (memq :image item))))
              (if img-cell
                  (setcar img-cell imgs)
                (nconc item (list :image imgs))))
            (let ((enable-cell (cdr (memq :enable item))))
              (if enable-cell
                  (setcar enable-cell t)
                (nconc item '(:enable t))))
            (let ((button-cell (cdr (memq :button item))))
              (if button-cell
                  (setcar button-cell `(:toggle . (memq ',key modifier-bar-modifier-list)))
                (nconc item `(:button (:toggle . (memq ',key modifier-bar-modifier-list))))))))))
    (force-mode-line-update t))

  (define-advice modifier-bar-button (:override (init-modifier-list) toggle)
    "Decode modifier bar events with toggle behaviour and cancellation support."
    (let ((old-text-conversion-style text-conversion-style)
          (modifier-bar-modifier-list (copy-sequence init-modifier-list)))
      (when (fboundp 'set-text-conversion-style)
        (set-text-conversion-style nil))
      (catch 'modifier-bar-cancel
        (unwind-protect
            (progn
              (frame-toggle-on-screen-keyboard nil nil)
              (force-mode-line-update)
              (let* ((modifiers (copy-sequence init-modifier-list))
                     event1
                     (overriding-text-conversion-style nil)
                     (event (read-event)))
                (while (eq event 'tool-bar)
                  (setq event1 (event-basic-type (read-event)))
                  (unless (memq event1 '(alt super hyper shift control meta))
                    (user-error "Unknown tool-bar event %s" event1))
                  (if (memq event1 modifiers)
                      (progn
                        (setq modifiers (delq event1 modifiers))
                        (setq modifier-bar-modifier-list (delq event1 modifier-bar-modifier-list)))
                    (push event1 modifiers)
                    (push event1 modifier-bar-modifier-list))
                  (unless modifiers
                    (throw 'modifier-bar-cancel []))
                  (force-mode-line-update)
                  (redisplay)
                  (setq event (read-event)))
                (vector (tool-bar-apply-modifiers event modifiers))))
          (unless (or (not (fboundp 'set-text-conversion-style))
                      (eq old-text-conversion-style text-conversion-style))
            (set-text-conversion-style old-text-conversion-style t))
          (setq modifier-bar-modifier-list nil)
          (force-mode-line-update)))))
  :config
  (add-to-list 'default-frame-alist '(tool-bar-position . bottom))
  (set-frame-parameter nil 'tool-bar-position 'bottom)
  (tool-bar-mode 1)
  (modifier-bar-mode 1)
  (add-hook 'modifier-bar-mode-hook #'my/modifier-bar-setup-toggle-buttons)
  (when (fboundp 'tool-bar-setup)
    (advice-add 'tool-bar-setup :after #'my/modifier-bar-setup-toggle-buttons))
  (my/modifier-bar-setup-toggle-buttons))

(provide 'setup-tool-bar)
;;; setup-tool-bar.el ends here
