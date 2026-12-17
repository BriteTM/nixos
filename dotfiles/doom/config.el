;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;;; --- Theme, Font & UI ---

(setq doom-font (font-spec :family "JetBrainsMono Nerd Font" :size 32 :weight 'semi-light)
      doom-theme 'doom-rayquaza)

(custom-set-faces!
  '(flymake-error   :underline (:style line :color "#f43841"))
  '(flymake-warning :underline (:style line :color "#ffdd33"))
  '(flymake-note    :underline (:style line :color "#95a99f")))

(after! eldoc-box
  (set-face-attribute 'eldoc-box-body nil :background "#1d172e" :foreground "#e4dcf5")
  (set-face-attribute 'eldoc-box-border nil :background "#a970ff"))

(after! rainbow-mode
  (setq rainbow-html-colors t))

;;; --- Core Editing & Environment ---

(setq display-line-numbers-type 'relative
      scroll-margin 10
      scroll-conservatively 101
      evil-escape-key-sequence "jk"
      evil-escape-delay 0.25
      compilation-scroll-output 'first-error)

(after! projectile
  (add-to-list 'projectile-project-root-files-bottom-up "Cargo.toml"))

(add-to-list 'trusted-content "~/chasm/")
(add-to-list 'trusted-content "~/Projects/")

;; Expose PlatformIO RISC-V toolchain to Eglot / clangd
(let ((pio-riscv-bin (expand-file-name "~/.platformio/packages/toolchain-riscv32-esp/bin")))
  (when (file-directory-p pio-riscv-bin)
    (add-to-list 'exec-path pio-riscv-bin)
    (setenv "PATH" (concat pio-riscv-bin ":" (getenv "PATH")))))

;;; --- Helpers ---

(defun my/find-file-in-nixos-doom ()
  "Find a file in the editable NixOS Doom config directory."
  (interactive)
  (doom-project-find-file "~/nixos-config/dotfiles/doom/"))

(defun my/set-exact-font-height (height)
  "Scale this buffer's text to HEIGHT (1/10 pt) relative to the global font.
Only remaps `default' so `header-line' and `mode-line' don't double-shrink."
  (let ((scale (/ height (float (face-attribute 'default :height (selected-frame))))))
    (face-remap-add-relative 'default :height scale)))

;;; --- Keybinds ---

(map! [remap +vc-gutter/previous-hunk] #'previous-error
      [remap +vc-gutter/next-hunk]     #'next-error
      :leader
      :desc "Save File"                      "w"   (cmd! (save-buffer) (message "File Saved"))
      :desc "<leader>e from oil"             "e"   #'dired-jump
      :desc "Find file in NixOS Doom config" "f p" #'my/find-file-in-nixos-doom
      :desc "Google Messages"                "o m" #'gm-chats
      :desc "Cycle theme"                    "t t" #'my/cycle-theme
      :desc "Toggle Pinout"                  "t p" #'my/toggle-image-popup
      :desc "Show line diagnostic"           "c d" #'my/show-flymake-error)

(map! :after cc-mode
      :map (c-mode-map c++-mode-map)
      :n "K" #'eldoc-box-help-at-point)

(map! :after rustic
      :map rustic-mode-map
      :n "K" #'my/rust-doc-at-point)

;;; --- Completion & Linting ---

(after! corfu
  (setq corfu-preselect 'first
        corfu-count 8
        corfu-max-width 60
        corfu-popupinfo-delay nil)
  (map! :map corfu-map
        :i "TAB" #'corfu-insert
        :i [tab] #'corfu-insert
        :i "C-n" #'corfu-next
        :i "C-p" #'corfu-previous))

(add-hook 'rustic-mode-hook
          (lambda ()
            (unless (my/ra--remote-p)
              (require 'flymake-clippy)
              (flymake-clippy-setup))
            (flymake-mode 1)))

;;; --- Eglot (LSP) ---

(after! eglot
  (setq eglot-extend-to-xref t
        eglot-code-action-indications nil)
  (add-to-list 'eglot-ignored-server-capabilities :inlayHintProvider)
  (add-to-list 'eglot-server-programs
               '(typst-ts-mode . ("tinymist")))
  (add-to-list 'eglot-server-programs
               '((c-mode c++-mode c-ts-mode c++-ts-mode)
                 . ("clangd"
                    "--background-index"
                    "--clang-tidy"
                    "--header-insertion=never"
                    "--query-driver=**")))
  (setq-default eglot-workspace-configuration
                '(:rust-analyzer
                  (:check (:allTargets :json-false)
                   :lru (:capacity 64)
                   :cachePriming (:enable :json-false)))))

(use-package! typst-ts-mode
  :mode "\\.typ\\'"
  :hook (typst-ts-mode . eglot-ensure))

;;; --- Dape (Debugger) ---

(dolist (hook '(dape-info-parent-mode-hook
                dape-repl-mode-hook))
  (add-hook hook (lambda () (my/set-exact-font-height 160))))

(after! dape
  ;; Collapse all info panels into ONE tabbed window
  (setq dape-info-buffer-window-groups
        '((dape-info-watch-mode
           dape-info-scope-mode
           dape-info-stack-mode
           dape-info-breakpoints-mode
           dape-info-threads-mode)))

  ;; Single full-width tabbed drawer on the bottom
  (add-to-list 'display-buffer-alist
               '("\\*dape-info.*\\*"
                 (display-buffer-in-side-window)
                 (side . bottom)
                 (slot . 0)
                 (window-height . 0.30)))

  ;; Keep *dape-repl* hidden in the background instead of popping a split
  (add-to-list 'display-buffer-alist
               '("\\*dape-repl\\*"
                 (display-buffer-no-window)
                 (allow-no-window . t))))

;;; --- Which-Key ---

(add-hook 'which-key-init-buffer-hook
          (lambda () (my/set-exact-font-height 200)))

(after! which-key
  (setq which-key-max-description-length 35)
  (dolist (pair '(("evil-mc-make-all-cursors"           . "match all")
                  ("evil-mc-undo-all-cursors"           . "clear all")
                  ("evil-mc-make-and-goto-next-match"   . "match next")
                  ("evil-mc-make-and-goto-prev-match"   . "match prev")
                  ("evil-mc-skip-and-goto-next-match"   . "skip next match")
                  ("evil-mc-skip-and-goto-prev-match"   . "skip prev match")
                  ("evil-mc-make-cursor-move-next-line" . "cursor down")
                  ("evil-mc-make-cursor-move-prev-line" . "cursor up")
                  ("evil-mc-make-and-goto-next-cursor"  . "goto next cursor")
                  ("evil-mc-make-and-goto-prev-cursor"  . "goto prev cursor")
                  ("evil-mc-skip-and-goto-next-cursor"  . "skip next cursor")
                  ("evil-mc-skip-and-goto-prev-cursor"  . "skip prev cursor")
                  ("evil-mc-make-and-goto-first-cursor" . "goto first cursor")
                  ("evil-mc-make-and-goto-last-cursor"  . "goto last cursor")
                  ("evil-mc-pause-cursors"              . "pause cursors")
                  ("evil-mc-resume-cursors"             . "resume cursors")
                  ("evil-mc-make-cursor-here"           . "cursor here")))
    (add-to-list 'which-key-replacement-alist
                 `((nil . ,(concat "\\`" (car pair) "\\'"))
                   . (nil . ,(cdr pair)))))
  ;; Fallback: strip "evil-mc-" from any other evil-mc command
  (add-to-list 'which-key-replacement-alist
               '((nil . "\\`evil-mc-\\(.*\\)") . (nil . "\\1"))))

;;; --- Local Modules ---

(load! "lisp/themes")
(load! "lisp/popups")
(load! "lisp/dape-probe-rs")
(load! "lisp/gm")

(load! "lisp/lsp-remote")

(add-hook 'after-init-hook
          (lambda ()
            (run-with-idle-timer
             3 nil
             (lambda ()
               (when (fboundp 'gm-watch-mode)
                 (gm-watch-mode 1))))))

(after! treesit
  (add-to-list 'treesit-language-source-alist
               '(typst "https://github.com/uben0/tree-sitter-typst")))
