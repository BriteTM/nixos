;;; lisp/lsp-remote.el --- Run rust-analyzer on another machine over SSH -*- lexical-binding: t; -*-

;; The editor stays on this machine; only the language server moves.
;;
;; Project files are mirrored (e.g. with Mutagen) to the SAME absolute path on
;; the remote host, so the file:// URIs Eglot sends are valid on both machines.
;; Buffer edits still reach the server instantly through LSP didChange; the
;; mirror only has to supply the files you have not opened.
;;
;; Machines with plenty of RAM (the laptop) keep running rust-analyzer locally.
;; Override `my/rust-analyzer-remote-host' with a `setq' before loading this
;; file to force either behaviour.

(defun my/low-memory-p ()
  "Non-nil on machines with under 12 GB of RAM (needs Emacs 29+)."
  (let ((total (and (fboundp 'memory-info) (car (memory-info)))))  ; KiB
    (and total (< total (* 12 1024 1024)))))

(defvar my/rust-analyzer-remote-host (and (my/low-memory-p) "chasm")
  "SSH host that runs rust-analyzer, or nil to run it locally.")

(defvar my/rust-analyzer-sync-root "~/Projects/"
  "Directory mirrored to the same path on `my/rust-analyzer-remote-host'.
Files outside it are analyzed by a local rust-analyzer instead.")

(defvar my/rust-analyzer-remote-command
  "PATH=\"$HOME/.cargo/bin:$PATH\" exec \"$(rustup which rust-analyzer)\""
  "Shell command run on the remote host.
Arch's rustup package does not put a rust-analyzer proxy on PATH, so ask
rustup where the component lives.  ~/.cargo/bin is added for rustup installs
done with the official script.")

(defvar my/rust-analyzer-tramp-deps t
  "When non-nil, open dependency/std sources that only exist on the remote
host (under .cargo or .rustup) through TRAMP, so go-to-definition works.")

(defun my/ra--remote-p ()
  "Non-nil if this buffer's file should be analyzed on the remote host."
  (and my/rust-analyzer-remote-host
       buffer-file-name
       (file-in-directory-p buffer-file-name
                            (expand-file-name my/rust-analyzer-sync-root))))

(defun my/rust-analyzer-contact (&rest _)
  "Eglot contact for rust-analyzer: over SSH for synced projects, else local."
  (if (my/ra--remote-p)
      (list "ssh" "-T"
            "-o" "BatchMode=yes"
            "-o" "LogLevel=ERROR"
            "-o" "ServerAliveInterval=15"
            "-o" "ServerAliveCountMax=3"
            my/rust-analyzer-remote-host
            my/rust-analyzer-remote-command)
    '("rust-analyzer")))

(defun my/ra--uri-to-path (orig &rest args)
  "Around advice: map remote-only dependency paths to TRAMP file names."
  (let ((path (apply orig args)))
    (if (and my/rust-analyzer-remote-host
             my/rust-analyzer-tramp-deps
             (stringp path)
             (not (file-remote-p path))
             (string-match-p "/\\.\\(cargo\\|rustup\\)/" path)
             (not (file-exists-p path)))
        (format "/ssh:%s:%s" my/rust-analyzer-remote-host path)
      path)))

(defun my/rust-maybe-eglot-ensure ()
  "Start Eglot automatically for projects that live on the remote analyzer."
  (when (my/ra--remote-p)
    (eglot-ensure)))

(after! eglot
  ;; Listed first so it wins over Eglot's built-in rust-analyzer entry.
  ;; rust-mode comes before rustic-mode so the LSP languageId is "rust".
  (add-to-list 'eglot-server-programs
               '((rust-ts-mode rust-mode rustic-mode) . my/rust-analyzer-contact))
  (setq eglot-autoshutdown t)
  (when my/rust-analyzer-remote-host
    ;; Run clippy inside rust-analyzer on the server, not cargo locally.
    (setq-default eglot-workspace-configuration
                  '(:rust-analyzer (:check (:command "clippy"
                                            :allTargets :json-false))))
    (advice-add (if (fboundp 'eglot-uri-to-path)
                    'eglot-uri-to-path
                  'eglot--uri-to-path)
                :around #'my/ra--uri-to-path)))

(add-hook 'rustic-mode-local-vars-hook #'my/rust-maybe-eglot-ensure 'append)

(provide 'lsp-remote)
;;; rust-remote.el ends here
