;;; setup-macher-agent-skills.el --- Macher-agent skills -*- lexical-binding: t; -*-

(use-package macher-agent-skills
  :vc (:url "https://github.com/elij/macher-agent"
            :lisp-dir "packages/macher-agent-skills"
            :rev :newest)
  :after macher-agent
  :preface
  (defun enable-default-agent-tools ()
    (dolist (tool-name '("get_current_datetime"
                         "inspect_context"
                         "edit_context"))
      (when-let* ((tool (ignore-errors (gptel-get-tool tool-name))))
        (add-to-list 'gptel-tools tool))))
  :config
  (macher-agent-skills-install)
  (macher-agent-initialize-skills)
  (add-hook 'gptel-mode-hook #'enable-default-agent-tools 100))

(provide 'setup-macher-agent-skills)
;;; setup-macher-agent-skills.el ends here
