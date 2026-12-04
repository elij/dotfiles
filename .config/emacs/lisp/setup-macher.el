;;; setup-macher.el --- Macher integration -*- lexical-binding: t; -*-

(use-package macher
  :vc (:url "https://github.com/kmontag/macher")
  :after gptel
  :custom
  (macher-action-buffer-ui 'org)
  :config
  (macher-install)
  (macher-enable)
  ;; Force macher to load before macher-agent.
  (provide 'macher-configured))

(provide 'setup-macher)
;;; setup-macher.el ends here
