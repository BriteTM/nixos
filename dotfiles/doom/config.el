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

(use-package! typst-ts-mode
  :mode "\\.typ\\'"
  :hook (typst-ts-mode . eglot-ensure))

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
  (setq corfu-auto t
        corfu-auto-delay 0.1
        corfu-auto-prefix 2
        corfu-cycle t
        corfu-preselect 'first
        corfu-count 8
        corfu-max-width 60
        corfu-popupinfo-delay '(0.3 . 0.1))
  (corfu-popupinfo-mode 1)
  (map! :map corfu-map
        "RET" nil
        [return] nil
        :i "RET" nil
        :i [return] nil
        "DEL" nil
        [backspace] nil
        :i "DEL" nil
        :i [backspace] nil
        :i "TAB" #'corfu-insert
        :i [tab] #'corfu-insert
        :i "C-n" #'corfu-next
        :i "C-p" #'corfu-previous))

;; Keep minibuffer completion matching our vanilla setup
(after! orderless
  (setq completion-styles '(orderless basic)
        completion-category-defaults nil
        completion-category-overrides '((file (styles partial-completion)))))

(add-hook 'rustic-mode-hook
          (lambda ()
            (unless (my/ra--remote-p)
              (require 'flymake-clippy)
              (flymake-clippy-setup))
            (flymake-mode 1)))

;;; --- Eglot (LSP) ---

(after! eglot
  (setq eglot-extend-to-xref t
        eglot-code-action-indications nil
        eglot-autoshutdown t
        eglot-events-buffer-config '(:size 0 :format full))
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
                  (:checkOnSave :json-false
                   :check (:allTargets :json-false)
                   :lru (:capacity 64)
                   :cachePriming (:enable :json-false)))))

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

(map! "M-<left>"  #'evil-window-left
      "M-<right>" #'evil-window-right
      "M-<up>"    #'evil-window-up
      "M-<down>"  #'evil-window-down)

;;; --- Dictionary & Fuzzy Word Lookup ---

(setq dictionary-server "dict.org")

(defvar my/dict-words-cache nil
  "Cached list of dictionary words for fast fuzzy lookup.")

(defun my/find-dict-file ()
  "Return the first readable word list path, or nil."
  (seq-find #'file-exists-p
            (mapcar #'expand-file-name
                    '("/usr/share/dict/words"
                      "/run/current-system/sw/share/dict/words"
                      "~/.local/share/dict/words"))))

(defun my/load-dict-words ()
  "Return cached words from `my/find-dict-file' with CR characters stripped."
  (or my/dict-words-cache
      (when-let ((dict-file (my/find-dict-file)))
        (setq my/dict-words-cache
              (with-temp-buffer
                (insert-file-contents dict-file)
                (goto-char (point-min))
                (while (search-forward "\r" nil t)
                  (replace-match "" nil t))
                (split-string (buffer-string) "\n" t))))))

(defun my/vertico-dict-pick (&optional insert-p)
  "Fuzzy-find a word in Vertico. With INSERT-P (or `C-u'), insert it; else define it."
  (interactive "P")
  (let* ((words (my/load-dict-words))
         (initial (thing-at-point 'word t))
         (word (completing-read (if insert-p "Insert word: " "Define word: ")
                                words nil nil initial)))
    (if insert-p
        (insert word)
      (dictionary-search word))))

(map! :leader
      :desc "Fuzzy define word (Vertico)" "s D" #'my/vertico-dict-pick
      :desc "Fuzzy insert word (Vertico)" "s i" (cmd! (my/vertico-dict-pick t)))

(use-package! cape
  :after corfu
  :init
  (defun my/org-cape-dict-setup ()
    (add-hook 'completion-at-point-functions #'cape-dict nil t))
  (add-hook 'org-mode-hook #'my/org-cape-dict-setup)
  :config
  (let ((dict-file (my/find-dict-file)))
    (when dict-file
      (setq cape-dict-file dict-file))))

(defun my/fuzzy-word-lookup (word)
  "Fuzzy-find WORD via `completing-read' and look up its definition."
  (interactive
   (list (completing-read "Dictionary word: "
                          (my/load-dict-words)
                          nil nil
                          (thing-at-point 'word t))))
  (dictionary-search word))

(map! :leader
      :desc "Dictionary at point" "d s" #'dictionary-search
      :desc "Fuzzy word lookup"     "d f" #'my/fuzzy-word-lookup)

;;; --- Reverse Dictionary + Thesaurus (fuzzy-find, bottom split pane) ---

(require 'cl-lib)

(defvar vertico-buffer-display-action) ; make the let-binding below dynamic

(defvar my/reverse-dict-file "~/.local/share/dict/defs/definitions.txt"
  "File of \"word :: definition\" lines.")

(defvar my/thesaurus-file "~/.local/share/dict/thesaurus.txt"
  "File of \"word :: syn1,syn2,...\" lines.")

(defvar my/reverse-dict-height 0.35
  "Fraction of the frame height used by the bottom pane.")

(defvar my/reverse-dict-list-width 0.40
  "Fraction of the bottom pane used by the word list.")

(defvar my/reverse-dict-text-scale -1
  "Text scale of the whole pane (0 = normal, -1 = one step smaller).")

(defvar my/reverse-dict-gloss-col 18
  "Column where the dimmed gloss starts in the word list.")

(defvar my/reverse-dict--def-win nil)
(defvar my/reverse-dict--list-win nil)

(defconst my/reverse-dict--buffer-name "*Reverse-Dict*")

(defface my/reverse-dict-title
  '((t :inherit font-lock-keyword-face :weight bold :height 1.3))
  "Headword in the right-hand pane.")

(defface my/reverse-dict-match
  '((t :inherit lazy-highlight :weight bold))
  "Query matches inside the right-hand pane.")

(defun my/reverse-dict--buffer ()
  "Return the (lazily created, pre-styled) definition buffer."
  (or (get-buffer my/reverse-dict--buffer-name)
      (with-current-buffer (get-buffer-create my/reverse-dict--buffer-name)
        (special-mode)
        (visual-line-mode 1)
        (hl-line-mode -1)
        (setq-local mode-line-format nil
                    cursor-type nil
                    line-spacing 0.15
                    left-margin-width 3
                    right-margin-width 3
                    show-trailing-whitespace nil
                    display-line-numbers nil)
        (text-scale-set my/reverse-dict-text-scale)
        (current-buffer))))

;; --- formatters for the right-hand pane ---

(defun my/reverse-dict--format (def)
  "One paragraph per numbered sense, Syn. and Note."
  (let ((case-fold-search nil))
    (thread-last (or def "")
                 (replace-regexp-in-string " \\([0-9]+\\. \\)\\([A-Z(\\[]\\)" "\n\n\\1\\2")
                 (replace-regexp-in-string " \\(Syn\\. \\|Note: \\)" "\n\n\\1"))))

(defun my/thesaurus--format (def)
  "Synonyms separated by a dot instead of bare commas."
  (mapconcat #'identity (split-string (or def "") " *[,;] *" t) "  ·  "))

(defun my/reverse-dict--show (word def query format-fn)
  "Render WORD and DEF (via FORMAT-FN, highlighting QUERY); return the buffer."
  (with-current-buffer (my/reverse-dict--buffer)
    (let ((inhibit-read-only t))
      (erase-buffer)
      (insert (propertize word 'face 'my/reverse-dict-title) "\n"
              (propertize (make-string 16 ?─) 'face 'shadow) "\n\n")
      (let ((start (point)))
        (insert (funcall format-fn def))
        (when (and query (not (string-empty-p query)))
          (save-excursion
            (goto-char start)
            (let ((case-fold-search t))
              ;; rg regex != Emacs regex, so never let a mismatch error out
              (ignore-errors
                (while (and (not (eobp)) (re-search-forward query nil t))
                  (if (= (match-beginning 0) (match-end 0))
                      (forward-char 1)
                    (add-face-text-property (match-beginning 0) (match-end 0)
                                            'my/reverse-dict-match))))))))
      (goto-char (point-min)))
    (current-buffer)))

(defun my/reverse-dict--display (buffer alist)
  "Display action for vertico-buffer: bottom pane, split list | definition."
  (let* ((list-win (display-buffer-at-bottom
                    buffer
                    (append `((window-height . ,my/reverse-dict-height)
                              (window-parameters (mode-line-format . none)))
                            alist)))
         (def-win (split-window
                   list-win
                   (round (* my/reverse-dict-list-width
                             (window-total-width list-win)))
                   'right)))
    (with-current-buffer buffer
      (text-scale-set my/reverse-dict-text-scale))
    (set-window-buffer def-win (my/reverse-dict--buffer))
    (set-window-parameter def-win 'mode-line-format 'none)
    (set-window-margins def-win 3 3)
    (setq my/reverse-dict--def-win def-win
          my/reverse-dict--list-win list-win)
    list-win))


;; --- generic engine ---

(cl-defun my/dict--run (&key file prompt format-fn rank rg-args)
  "Fuzzy-search FILE (\"word :: text\" lines) and insert the chosen word.
FORMAT-FN renders the text pane.  RANK non-nil sorts headwords that start
with the query first.  RG-ARGS are extra ripgrep flags."
  (require 'consult)
  (require 'vertico-buffer)
  (let* ((file (expand-file-name file))
         (defs (make-hash-table :test 'equal))
         (query "")
         (was-on (bound-and-true-p vertico-buffer-mode))
         (vertico-buffer-display-action '(my/reverse-dict--display))
         (choice
          (unwind-protect
              (progn
                (vertico-buffer-mode 1)
                (consult--read
                 (consult--dynamic-collection
                     (lambda (input)
                       (setq query input)
                       (clrhash defs)
                       (when (and input (not (string-empty-p input)))
                         (let ((words
                                (delq nil
                                      (mapcar
                                       (lambda (line)
                                         (when-let ((pos (string-search " :: " line)))
                                           (let ((word (substring line 0 pos)))
                                             (puthash word (substring line (+ pos 4)) defs)
                                             word)))
                                       (apply #'process-lines-ignore-status
                                              "rg" "-i" "--no-filename"
                                              (append rg-args (list "--" input file)))))))
                           (if rank
                               (sort words
                                     (lambda (a b)
                                       (let ((pa (string-prefix-p input a t))
                                             (pb (string-prefix-p input b t)))
                                         (cond ((and pa (not pb)) t)
                                               ((and (not pa) pb) nil)
                                               (t (string-lessp a b))))))
                             words)))))
                 :prompt prompt
                 :require-match t
                 :sort nil
                 :category 'reverse-dict
                 :initial "#"
                 :annotate
                 (lambda (cand)
                   (when-let* ((def (gethash cand defs))
                               (lw my/reverse-dict--list-win)
                               ((window-live-p lw)))
                     (let* ((k (expt text-scale-mode-step (- my/reverse-dict-text-scale)))
                            (room (- (floor (* k (window-width lw)))
                                     (ceiling (* k my/reverse-dict-gloss-col))
                                     2)))
                       (when (> room 8)
                         (concat (propertize " " 'display
                                             `(space :align-to ,my/reverse-dict-gloss-col))
                                 (propertize
                                  (truncate-string-to-width
                                   (replace-regexp-in-string ",\\([^ ]\\)" ", \\1" def)
                                   room nil nil "…")
                                  'face 'shadow))))))
                 :state
                 (lambda (action cand)
                   (when (and (eq action 'preview) cand
                              (window-live-p my/reverse-dict--def-win))
                     (let ((w my/reverse-dict--def-win))
                       (set-window-buffer
                        w (my/reverse-dict--show cand (gethash cand defs) query format-fn))
                       (set-window-margins w 3 3)
                       (set-window-start w 1)
                       (set-window-point w 1))))))
            ;; cleanup, also on C-g
            (unless was-on (vertico-buffer-mode -1))
            (when (window-live-p my/reverse-dict--def-win)
              (ignore-errors (delete-window my/reverse-dict--def-win)))
            (setq my/reverse-dict--def-win nil
                  my/reverse-dict--list-win nil)
            (when-let ((b (get-buffer my/reverse-dict--buffer-name)))
              (kill-buffer b)))))
    (when choice
      (insert (substring-no-properties choice)))))

;; --- commands ---

(defun my/reverse-dict ()
  "Reverse dictionary: describe a word, pick it."
  (interactive)
  (my/dict--run :file my/reverse-dict-file
                :prompt "Reverse dict: "
                :format-fn #'my/reverse-dict--format))

(defun my/thesaurus ()
  "Thesaurus: type a word, browse entries, pick a synonym."
  (interactive)
  (my/dict--run :file my/thesaurus-file
                :prompt "Thesaurus: "
                :format-fn #'my/thesaurus--format
                :rank t
                :rg-args '("-w")))

(map! :leader
      (:prefix ("d" . "dictionary")
       :desc "Reverse dictionary" "r" #'my/reverse-dict
       :desc "Thesaurus"          "t" #'my/thesaurus))
