;;; lisp/popups.el -*- lexical-binding: t; -*-

;; Pinout side-window toggle
(defvar my/popup-image-path "~/Documents/pinout.png"
  "Documentation Image")

(defun my/toggle-image-popup ()
  "Toggle a corner/side window displaying `my/popup-image-path'."
  (interactive)
  (let* ((buf (find-file-noselect my/popup-image-path))
         (win (get-buffer-window buf)))
    (if win
        (delete-window win)
      (with-current-buffer buf
        (setq-local image-auto-resize 'fit-window))
      (display-buffer-in-side-window
       buf
       '((side . right)
         (slot . 1)
         (window-width . 0.35)
         (window-parameters . ((no-other-window . t)
                               (no-delete-other-windows . t))))))))

;; Prevent flymake-popon-mode from ever auto-enabling
(advice-add #'flymake-popon-mode :override #'ignore)

(after! flymake-popon
  (when (locate-library "posframe")
    (setq flymake-popon-method 'posframe
          flymake-popon-posframe-border-width 2
          flymake-popon-posframe-extra-arguments
          '(:border-width 2
            :border-color "#45ae79"
            :background-color "#112e20"
            :left-fringe 8
            :right-fringe 8))))

(defun my/show-flymake-error ()
  "Show Flymake diagnostics for the current line in a floating popup."
  (interactive)
  (require 'flymake-popon)
  (let ((diags (flymake-diagnostics (line-beginning-position) (line-end-position))))
    (if (not diags)
        (message "No diagnostics on this line")
      (save-excursion
        (goto-char (flymake-diagnostic-beg (car diags)))
        (flymake-popon--show))
      (let (hide-fn)
        (setq hide-fn
              (lambda ()
                (unless (eq this-command #'my/show-flymake-error)
                  (flymake-popon--hide)
                  (remove-hook 'pre-command-hook hide-fn t))))
        (add-hook 'pre-command-hook hide-fn nil t)))))

;;; lisp/popups.el -*- lexical-binding: t; -*-

;; Pinout side-window toggle
(defvar my/popup-image-path "~/Documents/pinout.png"
  "Documentation Image")

(defun my/toggle-image-popup ()
  "Toggle a corner/side window displaying `my/popup-image-path'."
  (interactive)
  (let* ((buf (find-file-noselect my/popup-image-path))
         (win (get-buffer-window buf)))
    (if win
        (delete-window win)
      (with-current-buffer buf
        (setq-local image-auto-resize 'fit-window))
      (display-buffer-in-side-window
       buf
       '((side . right)
         (slot . 1)
         (window-width . 0.35)
         (window-parameters . ((no-other-window . t)
                               (no-delete-other-windows . t))))))))

;; Prevent flymake-popon-mode from ever auto-enabling
(advice-add #'flymake-popon-mode :override #'ignore)

(after! flymake-popon
  (when (locate-library "posframe")
    (setq flymake-popon-method 'posframe
          flymake-popon-posframe-border-width 2
          flymake-popon-posframe-extra-arguments
          '(:border-width 2
            :border-color "#45ae79"
            :background-color "#112e20"
            :left-fringe 8
            :right-fringe 8))))

(defun my/show-flymake-error ()
  "Show Flymake diagnostics for the current line in a floating popup."
  (interactive)
  (require 'flymake-popon)
  (let ((diags (flymake-diagnostics (line-beginning-position) (line-end-position))))
    (if (not diags)
        (message "No diagnostics on this line")
      (save-excursion
        (goto-char (flymake-diagnostic-beg (car diags)))
        (flymake-popon--show))
      (let (hide-fn)
        (setq hide-fn
              (lambda ()
                (unless (eq this-command #'my/show-flymake-error)
                  (flymake-popon--hide)
                  (remove-hook 'pre-command-hook hide-fn t))))
        (add-hook 'pre-command-hook hide-fn nil t)))))

(defun my/rust-local-doc-at-point ()
  "Show local `cargo doc' HTML for the symbol at point in a floating posframe."
  (interactive)
  (require 'posframe)
  (require 'shr)
  (require 'dom)
  (let* ((sym (thing-at-point 'symbol t))
         (root (locate-dominating-file default-directory "Cargo.toml"))
         (target-dir (and root (expand-file-name "target" root)))
         (pattern (format "^\\(struct\\|enum\\|trait\\|fn\\|macro\\|type\\)\\.%s\\.html$"
                          (regexp-quote (or sym ""))))
         (doc-file (when (and sym target-dir (file-directory-p target-dir))
                     (car (directory-files-recursively
                           target-dir pattern nil
                           (lambda (dir)
                             (not (string-match-p "/\\(debug\\|release\\|build\\|deps\\|incremental\\)$" dir))))))))
    (if (not doc-file)
        (message "No local doc page for `%s' (run `cargo doc --offline' or check a type name)" sym)
      (let ((buf (get-buffer-create " *rust-doc-popup*")))
        (with-current-buffer buf
          (erase-buffer)
          (let ((dom (with-temp-buffer
                       (insert-file-contents doc-file)
                       (libxml-parse-html-region (point-min) (point-max)))))
            (let ((shr-width 76)
                  (shr-use-colors nil))
              (shr-insert-document (or (dom-by-id dom "^main-content$") dom))))
          (goto-char (point-min)))
        (posframe-show buf
                       :poshandler #'posframe-poshandler-point-bottom-left-corner
                       :max-width 80
                       :max-height 25
                       :border-width 2
                       :border-color "#45ae79"
                       :background-color "#112e20"
                       :foreground-color "#baebd2"
                       :left-fringe 8
                       :right-fringe 8)
        (let (hide-fn)
          (setq hide-fn
                (lambda ()
                  (unless (eq this-command #'my/rust-local-doc-at-point)
                    (posframe-hide buf)
                    (remove-hook 'pre-command-hook hide-fn t))))
          (add-hook 'pre-command-hook hide-fn nil t))))))
