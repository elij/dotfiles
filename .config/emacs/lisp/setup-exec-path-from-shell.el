;;; setup-exec-path-from-shell.el --- Cached and async environment setup -*- lexical-binding: t; -*-

(defconst my/env-cache-file (locate-user-emacs-file "env-cache.el"))

(defun my/apply-env (env-alist)
  "Apply ENV-ALIST of (VAR . VALUE) pairs to Emacs environment and `exec-path'."
  (dolist (pair env-alist)
    (let ((var (car pair))
          (val (cdr pair)))
      (when (and val (not (equal val "")))
        (setenv var val)
        (when (string= var "PATH")
          (setq exec-path (append (parse-colon-path val)
                                  (list exec-directory))))))))

(defun my/write-env-cache (env-alist)
  "Write ENV-ALIST to `my/env-cache-file'."
  (with-temp-file my/env-cache-file
    (prin1 env-alist (current-buffer))))

(defun my/start-local-llama-server ()
  "Start local llama-server in the background if not already running."
  (let ((process-name "llama-server")
        (buffer-name "*llama-server-log*"))
    (unless (get-process process-name)
      (when (executable-find "llama-server")
        (let ((process (start-process
                        process-name buffer-name
                        "llama-server"
                        "--port" "11434"
                        "-c" "65536"
                        "-ngl" "99"
                        "--models-preset"
                        (expand-file-name "~/.llama-models.ini"))))
          (set-process-query-on-exit-flag process nil))))))

(defun my/refresh-env-async (gui-p on-done)
  "Refresh environment variables in a single asynchronous subprocess.
When GUI-P is non-nil, import PATH and MANPATH from a login shell and
update `my/env-cache-file'.  Call ON-DONE when the process exits."
  (let* ((cmd (if gui-p
                  (list (or (getenv "SHELL") "/bin/sh") "-l" "-c"
                        (concat
                         "printf '__ENV_START__\\0%s\\0%s\\0' \"$PATH\" \"$MANPATH\"; "
                         "if command -v gpgconf >/dev/null 2>&1; then "
                         "printf '%s\\0%s\\0__ENV_END__' "
                         "\"$(gpgconf --list-dirs agent-ssh-socket 2>/dev/null)\" "
                         "\"$(gpgconf --list-dirs agent-info 2>/dev/null)\"; "
                         "else printf '\\0\\0__ENV_END__'; fi"))
                (list "/bin/sh" "-c"
                      (concat
                       "if command -v gpgconf >/dev/null 2>&1; then "
                       "printf '__ENV_START__\\0\\0\\0%s\\0%s\\0__ENV_END__' "
                       "\"$(gpgconf --list-dirs agent-ssh-socket 2>/dev/null)\" "
                       "\"$(gpgconf --list-dirs agent-info 2>/dev/null)\"; "
                       "fi"))))
         (buf (generate-new-buffer " *env-refresh*")))
    (make-process
     :name "env-refresh"
     :buffer buf
     :noquery t
     :connection-type 'pipe
     :command cmd
     :sentinel
     (lambda (proc _event)
       (when (memq (process-status proc) '(exit signal))
         (unwind-protect
             (when (zerop (process-exit-status proc))
               (let ((raw (with-current-buffer buf (buffer-string))))
                 (when (string-match
                        "__ENV_START__\0\\([^\0]*\\)\0\\([^\0]*\\)\0\\([^\0]*\\)\0\\([^\0]*\\)\0__ENV_END__"
                        raw)
                   (let ((env-alist
                          (if gui-p
                              (list (cons "PATH" (match-string 1 raw))
                                    (cons "MANPATH" (match-string 2 raw))
                                    (cons "SSH_AUTH_SOCK" (match-string 3 raw))
                                    (cons "GPG_AGENT_INFO" (match-string 4 raw)))
                            (list (cons "SSH_AUTH_SOCK" (match-string 3 raw))
                                  (cons "GPG_AGENT_INFO" (match-string 4 raw))))))
                     (my/apply-env env-alist)
                     (when gui-p
                       (my/write-env-cache env-alist))))))
           (kill-buffer buf)
           (when on-done (funcall on-done))))))))

(when (and (memq window-system '(mac ns x))
           (file-readable-p my/env-cache-file))
  (with-temp-buffer
    (insert-file-contents my/env-cache-file)
    (my/apply-env (read (current-buffer)))))

(add-hook 'emacs-startup-hook
          (lambda ()
            (my/refresh-env-async (memq window-system '(mac ns x))
                                  #'my/start-local-llama-server)))

(add-hook 'kill-emacs-hook
          (lambda ()
            (when-let* ((proc (get-process "llama-server")))
              (kill-process proc))))

(provide 'setup-exec-path-from-shell)
;;; setup-exec-path-from-shell.el ends here
