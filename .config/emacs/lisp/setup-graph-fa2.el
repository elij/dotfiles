;;; setup-graph-fa2.el --- ForceAtlas2 graph layout -*- lexical-binding: t; -*-

(use-package graph-fa2
  :vc (:url "https://github.com/elij/graph-fa2")
  :defer t
  :commands (graph-fa2-start graph-fa2-render)
  :config
  (setq graph-fa2-surface-constraint 'none
        graph-fa2-horizon-threshold 131768))

(provide 'setup-graph-fa2)
;;; setup-graph-fa2.el ends here
