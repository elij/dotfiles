;;; eshell_command.el --- Eshell command tool for Macher Agent -*- lexical-binding: t; -*-

(require 'cl-lib)
(require 'eshell)
(require 'subr-x)
(require 'macher-agent-core)
(require 'macher-agent-tools)
(require 'macher-agent-vfs)

(setq macher-agent-eshell-command-tool
      (gptel-make-tool
       :name "eshell_command"
       :description "Executes a command or sends a control signal in an existing Eshell buffer (including active remote SSH sessions), waiting up to `timeout` seconds for output to complete and returning only the newly appended output plus exact buffer line numbers.

Behaviour:
- Local Eshell built-ins complete immediately. Local external commands wait for process exit.
- Inside interactive subprocesses (such as SSH), waits for `expect_regex` or a settled shell prompt, up to `timeout` seconds (default 10s). If still running at timeout, returns STILL_RUNNING with partial output and `next_offset` rather than blocking, preserving async recovery from slow commands or network stalls.
- Omit `command` and pass `signal` to interrupt or control a running job (use `SIGINT` first to send Ctrl-C to a remote job without closing SSH; `SSH_ESCAPE` sends `\\r~.` to tear down a wedged SSH session; `EOF` sends Ctrl-D and will exit a remote login shell if at a prompt).
- Omit both `command` and `signal` to wait longer for output from an already-running command.
- For multiline remote shell scripts, wrap commands in a subshell `( ... )` so remote bash does not emit intermediate prompts."
       :category "execution"
       :args '((:name "buffer_name"
                      :type "string"
                      :description "Name of the target Eshell buffer (for example `*eshell*`).")
               (:name "command"
                      :type "string"
                      :optional t
                      :description "Shell command to execute in Eshell. Omit or pass empty string when only sending a `signal` or waiting for more output from a running command.")
               (:name "signal"
                      :type "string"
                      :enum ["SIGINT" "EOF" "SIGTSTP" "SIGQUIT" "SIGKILL" "SSH_ESCAPE"]
                      :optional t
                      :description "Control signal to send to the active foreground process instead of running a command. `SIGINT` sends Ctrl-C (cancels remote job without killing SSH on a PTY); `EOF` sends Ctrl-D; `SIGTSTP` sends Ctrl-Z; `SIGQUIT` sends Ctrl-backslash; `SSH_ESCAPE` sends `\\r~.` to disconnect a wedged SSH session; `SIGKILL` kills the local Eshell subprocess.")
               (:name "timeout"
                      :type "number"
                      :optional t
                      :description "Maximum seconds to wait for output completion (default 10, max 120; 3 for signals). Set to 0 for immediate non-blocking return.")
               (:name "expect_regex"
                      :type "string"
                      :optional t
                      :description "Optional Emacs regexp to match in new output as the completion signal (for example `=== DONE ===` or an interactive prompt). Overrides automatic prompt detection.")
               (:name "max_output_lines"
                      :type "number"
                      :optional t
                      :description "Maximum tail lines of new output returned in the tool result (default 200, max 1000; 0 disables truncation). Full output stays in the Eshell buffer."))
       :async t
       :function (macher-agent-with-presentation-context (buffer-name command signal timeout expect-regex max-output-lines)
                   (let ((native-fn (get 'macher-agent-eshell-command-tool 'ptc-function)))
                     (funcall native-fn buffer-name command context nil signal timeout expect-regex max-output-lines callback)
                     nil))))

(put 'macher-agent-eshell-command-tool 'ptc-function
     (lambda (buffer-name &optional command context _root signal timeout expect-regex max-output-lines callback)
       (cl-labels
           ((get-fg-proc (buf)
              (with-current-buffer buf
                (or (and (fboundp 'eshell-head-process)
                         (funcall (symbol-function 'eshell-head-process)))
                    (get-buffer-process buf))))
            (last-line (buf)
              (with-current-buffer buf
                (let ((inhibit-field-text-motion t))
                  (save-excursion
                    (goto-char (point-max))
                    (buffer-substring-no-properties (line-beginning-position) (point-max))))))
            (prompt-ready-p (line initial-prompt)
              (and (stringp line)
                   (not (string-empty-p line))
                   (not (string-match-p "\\`[ \t>]+\\'" line))
                   (or (and (stringp initial-prompt)
                            (not (string-empty-p initial-prompt))
                            (string= line initial-prompt))
                       (and (stringp initial-prompt)
                            (string-match "\\`\\([^ \t\r\n@]+@[^ \t\r\n:]+:\\)" initial-prompt)
                            (let ((prefix (match-string 1 initial-prompt)))
                              (and (string-prefix-p prefix line)
                                   (string-match-p "[$#%] ?\\'" line))))
                       (string-match-p "\\`[^ \t\r\n@]+@[^ \t\r\n:]+:[^\r\n]*[$#%] ?\\'" line)
                       (string-match-p "\\`([^ \t\r\n]+) ?[>#] ?\\'" line)
                       (and (< (length line) 120)
                            (not (string-prefix-p " " line))
                            (string-match-p "[^ \t>] [$#%] \\'" line)))))
            (send-sig (buf sig)
              (with-current-buffer buf
                (let* ((norm (upcase (string-trim (or sig ""))))
                       (proc (get-fg-proc buf))
                       (tty (and proc (process-tty-name proc))))
                  (unless (and proc (eq (process-status proc) 'run))
                    (error "No running foreground process in Eshell buffer '%s' to receive %s"
                           (buffer-name buf) norm))
                  (pcase norm
                    ("SIGINT"
                     (if tty
                         (process-send-string proc "\x03")
                       (interrupt-process proc t))
                     (format "SIGINT (%s)" (if tty "Ctrl-C to PTY" "interrupt-process")))
                    ("EOF"
                     (if tty
                         (process-send-string proc "\x04")
                       (process-send-eof proc))
                     (format "EOF (%s)" (if tty "Ctrl-D to PTY" "process-send-eof")))
                    ("SIGTSTP"
                     (if tty
                         (process-send-string proc "\x1a")
                       (stop-process proc t))
                     (format "SIGTSTP (%s)" (if tty "Ctrl-Z to PTY" "stop-process")))
                    ("SIGQUIT"
                     (if tty
                         (process-send-string proc "\x1c")
                       (quit-process proc t))
                     (format "SIGQUIT (%s)" (if tty "Ctrl-backslash to PTY" "quit-process")))
                    ("SSH_ESCAPE"
                     (process-send-string proc "\r~.")
                     "SSH_ESCAPE (CR ~.)")
                    ("SIGKILL"
                     (kill-process proc)
                     "SIGKILL (kill-process)")
                    (_
                     (error "Unsupported signal '%s'; expected one of SIGINT, EOF, SIGTSTP, SIGQUIT, SIGKILL, SSH_ESCAPE"
                            sig))))))
            (format-res (target-buffer actual-name output-start-pos mode status elapsed max-lines signal-desc)
              (with-current-buffer target-buffer
                (let* ((end-pos (point-max))
                       (safe-start (min output-start-pos end-pos))
                       (raw-delta (buffer-substring-no-properties safe-start end-pos))
                       (trimmed-delta (if (string-prefix-p "\n" raw-delta)
                                          (substring raw-delta 1)
                                        raw-delta))
                       (start-line (line-number-at-pos safe-start t))
                       (end-line (line-number-at-pos end-pos t))
                       (total-lines end-line)
                       (next-offset end-line)
                       (proc (get-fg-proc target-buffer))
                       (proc-info (if proc
                                      (format "%s [%s]" (process-name proc) (process-status proc))
                                    "none"))
                       (lines (if (string-empty-p trimmed-delta)
                                  nil
                                (split-string trimmed-delta "\n")))
                       (n-lines (length lines))
                       (truncated-note "")
                       (body trimmed-delta))
                  (when (and (integerp max-lines) (> max-lines 0) (> n-lines max-lines))
                    (setq body (string-join (last lines max-lines) "\n"))
                    (setq truncated-note
                          (format "\n[output truncated: showing last %d of %d new lines; full range is lines %d-%d in %s]"
                                  max-lines n-lines start-line end-line actual-name)))
                  (let* ((header
                          (cond
                           ((eq mode 'signal)
                            (format "SIGNAL_SENT (%s) in %s (status: %s, elapsed %.2fs, lines %d-%d of %d, proc: %s)"
                                    signal-desc actual-name status elapsed start-line end-line total-lines proc-info))
                           ((eq status 'completed)
                            (format "COMPLETED in %s (elapsed %.2fs, lines %d-%d of %d, proc: %s)"
                                    actual-name elapsed start-line end-line total-lines proc-info))
                           (t
                            (format "STILL_RUNNING in %s after %.2fs timeout (lines %d-%d of %d, next_offset: %d, proc: %s). Use read_buffer_in_workspace with offset=%d (or wait_seconds), eshell_command with empty command to wait longer, or signal=\"SIGINT\" to interrupt."
                                    actual-name elapsed start-line end-line total-lines next-offset proc-info next-offset)))))
                    (if (string-empty-p (string-trim body))
                        (concat header truncated-note "\n\n(no new output)")
                      (concat header truncated-note "\n\n=== ESHELL OUTPUT ===\n" body))))))
            (check-done-p (target-buffer output-start-pos had-subproc initial-prompt exp-re now last-change-time settle-sec)
              (with-current-buffer target-buffer
                (let* ((cur-end (point-max))
                       (proc (get-fg-proc target-buffer))
                       (proc-running (and proc (eq (process-status proc) 'run)))
                       (quiet-for (- now last-change-time)))
                  (cond
                   ((and (stringp exp-re) (not (string-empty-p exp-re)))
                    (let ((new-text (buffer-substring-no-properties (min output-start-pos cur-end) cur-end)))
                      (and (string-match-p exp-re new-text)
                           (>= quiet-for 0.1))))
                   ((not had-subproc)
                    (and (not proc-running)
                         (>= quiet-for 0.05)))
                   (t
                    (or (and (not proc-running)
                             (>= quiet-for 0.05))
                        (and (> cur-end output-start-pos)
                             (>= quiet-for settle-sec)
                             (prompt-ready-p (last-line target-buffer) initial-prompt)))))))))
         (let* ((resolve-buf-fn (if (fboundp 'macher-agent-resolve-buffer-name)
                                    #'macher-agent-resolve-buffer-name
                                  (symbol-function 'macher-agent--resolve-buffer-name)))
                (ensure-acc-fn (if (fboundp 'macher-agent-vfs-ensure-access)
                                   #'macher-agent-vfs-ensure-access
                                 (symbol-function 'macher-agent--ensure-access)))
                (update-ctx-fn (if (fboundp 'macher-agent-vfs-update-context-file)
                                   #'macher-agent-vfs-update-context-file
                                 (symbol-function 'macher-agent--update-context-file)))
                (auto-sync-fn (if (fboundp 'macher-agent-vfs-auto-sync-context)
                                  #'macher-agent-vfs-auto-sync-context
                                (symbol-function 'macher-agent--auto-sync-context)))
                (ctx (or (macher-agent-resolve-context context)
                         (macher-agent-resolve-context (current-buffer))
                         (macher-agent-resolve-context nil)))
                (actual-name (funcall resolve-buf-fn buffer-name))
                (was-live (get-buffer actual-name))
                (target-buffer (or was-live (get-buffer-create actual-name)))
                (access-ok nil)
                (has-signal (and (stringp signal) (not (string-empty-p (string-trim signal)))))
                (has-cmd (and (stringp command) (not (string-empty-p command))))
                (mode (cond (has-signal 'signal) (has-cmd 'command) (t 'wait)))
                (default-timeout (if has-signal 3.0 10.0))
                (eff-timeout (max 0.0 (min 120.0 (float (if (numberp timeout) timeout default-timeout)))))
                (eff-max-lines (if (numberp max-output-lines)
                                   (max 0 (min 1000 (round max-output-lines)))
                                 200))
                (settle-sec 0.35)
                (had-subproc nil)
                (initial-prompt "")
                (output-start-pos 1)
                (signal-desc nil)
                (start-time (float-time)))
           (unwind-protect
               (progn
                 (when (macher-agent-valid-context-p ctx)
                   (funcall ensure-acc-fn ctx actual-name))
                 (setq access-ok t))
             (when (and (not access-ok)
                        (not was-live)
                        (buffer-live-p target-buffer))
               (kill-buffer target-buffer)))
           (with-current-buffer target-buffer
             (unless (derived-mode-p 'eshell-mode)
               (eshell-mode))
             (goto-char (point-max))
             (let ((proc (get-fg-proc target-buffer)))
               (setq had-subproc (and proc (eq (process-status proc) 'run))))
             (setq initial-prompt (last-line target-buffer))
             (pcase mode
               ('signal
                (setq output-start-pos (point-max))
                (setq signal-desc (send-sig target-buffer signal)))
               ('command
                (insert command)
                (eshell-send-input)
                (setq output-start-pos
                      (or (and (boundp 'eshell-last-input-end)
                               (marker-position eshell-last-input-end))
                          (point-max))))
               ('wait
                (setq output-start-pos (point-max)))))
           (let* ((finish-fn
                   (lambda (status)
                     (let ((elapsed (- (float-time) start-time)))
                       (when (and (macher-agent-valid-context-p ctx) (buffer-live-p target-buffer))
                         (let ((full-content (with-current-buffer target-buffer
                                               (buffer-substring-no-properties (point-min) (point-max)))))
                           (funcall update-ctx-fn ctx actual-name full-content)
                           (funcall auto-sync-fn ctx)))
                       (format-res target-buffer actual-name output-start-pos
                                   mode status elapsed eff-max-lines signal-desc))))
                  (instant-done
                   (and (eq mode 'command)
                        (not had-subproc)
                        (not (and (stringp expect-regex) (not (string-empty-p expect-regex))))
                        (let ((proc (get-fg-proc target-buffer)))
                          (not (and proc (eq (process-status proc) 'run)))))))
             (cond
              (instant-done
               (let ((res (funcall finish-fn 'completed)))
                 (when (functionp callback) (funcall callback res))
                 res))
              ((<= eff-timeout 0.0)
               (let ((res (funcall finish-fn 'still_running)))
                 (when (functionp callback) (funcall callback res))
                 res))
              ((functionp callback)
               (let* ((last-end (with-current-buffer target-buffer (point-max)))
                      (last-change-time start-time)
                      (caller-buf (current-buffer))
                      (timer nil))
                 (setq timer
                       (run-with-timer
                        0.05 0.05
                        (lambda ()
                          (condition-case err
                              (if (not (buffer-live-p target-buffer))
                                  (progn
                                    (when (timerp timer) (cancel-timer timer))
                                    (let ((msg (format "ERROR: Eshell buffer '%s' was killed while running." actual-name)))
                                      (if (buffer-live-p caller-buf)
                                          (with-current-buffer caller-buf (funcall callback msg))
                                        (funcall callback msg))))
                                (let* ((now (float-time))
                                       (cur-end (with-current-buffer target-buffer (point-max))))
                                  (when (/= cur-end last-end)
                                    (setq last-end cur-end)
                                    (setq last-change-time now))
                                  (let* ((done (check-done-p
                                                target-buffer output-start-pos had-subproc
                                                initial-prompt expect-regex
                                                now last-change-time settle-sec))
                                         (timed-out (>= (- now start-time) eff-timeout)))
                                    (when (or done timed-out)
                                      (when (timerp timer) (cancel-timer timer))
                                      (let ((res (funcall finish-fn (if done 'completed 'still_running))))
                                        (if (buffer-live-p caller-buf)
                                            (with-current-buffer caller-buf (funcall callback res))
                                          (funcall callback res)))))))
                            (error
                             (when (timerp timer) (cancel-timer timer))
                             (let ((err-msg (format "ERROR: %s" (error-message-string err))))
                               (if (buffer-live-p caller-buf)
                                   (with-current-buffer caller-buf (funcall callback err-msg))
                                 (funcall callback err-msg))))))))
                 nil))
              (t
               (let ((last-end (with-current-buffer target-buffer (point-max)))
                     (last-change-time start-time)
                     (done nil))
                 (while (and (not done)
                             (buffer-live-p target-buffer)
                             (< (- (float-time) start-time) eff-timeout))
                   (accept-process-output nil 0.05)
                   (when (buffer-live-p target-buffer)
                     (let* ((now (float-time))
                            (cur-end (with-current-buffer target-buffer (point-max))))
                       (when (/= cur-end last-end)
                         (setq last-end cur-end)
                         (setq last-change-time now))
                       (when (check-done-p
                              target-buffer output-start-pos had-subproc
                              initial-prompt expect-regex
                              now last-change-time settle-sec)
                         (setq done t)))))
                 (funcall finish-fn (if done 'completed 'still_running))))))))))
