;;; eshell_clear.el --- Clear Eshell scrollback tool for Macher Agent -*- lexical-binding: t; -*-

;;; Commentary:
;; Provides the `eshell_clear' gptel tool to clear scrollback in an authorised
;; Eshell buffer via `eshell/clear' while keeping the active shell or SSH
;; session intact.

;;; Code:

(require 'eshell)
(require 'esh-mode)
(require 'gptel)
(require 'macher-agent-core)
(require 'macher-agent-tools)
(require 'macher-agent-vfs)

(setq macher-agent-eshell-clear-tool
      (gptel-make-tool
       :name "eshell_clear"
       :description "Clear scrollback output in an existing Eshell buffer in the agent's permitted scope by running `eshell/clear' with scrollback clearing enabled, preserving the active prompt and any running SSH or foreground session. Clearly after reading the eshell is recommended to keep context concise."
       :category "execution"
       :args '((:name "buffer_name"
                      :type "string"
                      :description "Name of the target Eshell buffer (for example `*eshell*')."))
       :async t
       :function (macher-agent-with-presentation-context (buffer-name)
                   (let* ((resolve-buf-fn
                           (if (fboundp 'macher-agent-resolve-buffer-name)
                               #'macher-agent-resolve-buffer-name
                             (symbol-function 'macher-agent--resolve-buffer-name)))
                          (ensure-acc-fn
                           (if (fboundp 'macher-agent-vfs-ensure-access)
                               #'macher-agent-vfs-ensure-access
                             (symbol-function 'macher-agent--ensure-access)))
                          (update-ctx-fn
                           (if (fboundp 'macher-agent-vfs-update-context-file)
                               #'macher-agent-vfs-update-context-file
                             (symbol-function 'macher-agent--update-context-file)))
                          (auto-sync-fn
                           (if (fboundp 'macher-agent-vfs-auto-sync-context)
                               #'macher-agent-vfs-auto-sync-context
                             (symbol-function 'macher-agent--auto-sync-context)))
                          (ctx (or (macher-agent-resolve-context context)
                                   (macher-agent-resolve-context (current-buffer))
                                   (macher-agent-resolve-context nil)))
                          (actual-name (funcall resolve-buf-fn buffer-name))
                          (target-buffer (get-buffer actual-name)))
                     (unless (and target-buffer (buffer-live-p target-buffer))
                       (error "Eshell buffer '%s' does not exist" actual-name))
                     (when (macher-agent-valid-context-p ctx)
                       (funcall ensure-acc-fn ctx actual-name))
                     (let (before-chars before-lines after-chars after-lines)
                       (with-current-buffer target-buffer
                         (unless (derived-mode-p 'eshell-mode)
                           (error "Buffer '%s' is not an Eshell buffer (major-mode: %s)"
                                  actual-name major-mode))
                         (setq before-chars (buffer-size)
                               before-lines (line-number-at-pos (point-max) t))
                         (eshell/clear t)
                         (setq after-chars (buffer-size)
                               after-lines (line-number-at-pos (point-max) t)))
                       (when (and (macher-agent-valid-context-p ctx)
                                  (buffer-live-p target-buffer))
                         (let ((full-content (with-current-buffer target-buffer
                                               (buffer-substring-no-properties
                                                (point-min) (point-max)))))
                           (funcall update-ctx-fn ctx actual-name full-content)
                           (funcall auto-sync-fn ctx)))
                       (format "CLEARED Eshell buffer %s (before: %d lines / %d chars, after: %d lines / %d chars)."
                               actual-name before-lines before-chars after-lines after-chars))))))

;;; eshell_clear.el ends here
