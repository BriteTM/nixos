;;; lisp/themes.el -*- lexical-binding: t; -*-

;; Gruber-Forest overrides (applied automatically when everforest-hard-dark loads)
(custom-theme-set-faces! 'everforest-hard-dark
  '(default :background "#091d13")
  '(solaire-default-face :background "#091d13")
  '(fringe :background "#091d13")
  '(line-number :background "#091d13")
  '(line-number-current-line :background "#091d13")
  '(corfu-default :foreground "#e4e4ef" :background "#0d2419")
  '(corfu-current :foreground "#ffffff" :background "#1c3d2e")
  '(corfu-border :background "#2e5442")
  '(corfu-annotations :foreground "#8a9e93")
  '(mode-line :background "#0d2419" :foreground "#e4e4ef")
  '(mode-line-inactive :background "#07160e" :foreground "#5c7568")
  '(doom-modeline-evil-normal-state :foreground "#73c936" :weight bold)
  '(doom-modeline-evil-insert-state :foreground "#ffdd33" :weight bold)
  '(doom-modeline-evil-visual-state :foreground "#9e95c7" :weight bold)
  '(doom-modeline-buffer-file :foreground "#e4e4ef" :weight bold)
  '(doom-modeline-lsp-success :foreground "#73c936")
  '(doom-modeline-urgent :foreground "#f43841" :weight bold)
  '(doom-modeline-warning :foreground "#ffdd33" :weight bold))

;; Theme Switcher
(defvar my/themes '(gruber-darker everforest-hard-dark)
  "List of themes to cycle through.")

(defun my/cycle-theme ()
  "Disable current themes and load the next theme in `my/themes'."
  (interactive)
  (let* ((current (car custom-enabled-themes))
         (next (or (cadr (memq current my/themes))
                   (car my/themes))))
    (mapc #'disable-theme custom-enabled-themes)
    (load-theme next t)
    (message "Theme: %s" next)))
