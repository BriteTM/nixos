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

(defvar my/rust-analyzer-sync-root "~/chasm/"
  "Local directory that Syncthing mirrors to the remote host.
Files outside it are analyzed by a local rust-analyzer instead.")

(defvar my/rust-analyzer-remote-root "/home/britessh/chasm/Projects/"
  "Absolute path on the remote host of the directory that corresponds to
`my/rust-analyzer-sync-root'.  The two need not be the same path.")

(defvar my/rust-analyzer-remote-command
  "PATH=\"$HOME/.cargo/bin:$PATH\" exec \"$(rustup which rust-analyzer)\""
  "Shell command run on the remote host.
Arch's rustup package does not put a rust-analyzer proxy on PATH, so ask
rustup where the component lives.  ~/.cargo/bin is added for rustup installs
done with the official script.")

(defvar my/rust-analyzer-tramp-deps t
  "When non-nil, open dependency/std sources that only exist on the remote
host (under .cargo or .rustup) through TRAMP, so go-to-definition works.")

(defconst my/ra--server-entry
  '((rust-ts-mode rust-mode rustic-mode) . my/rust-analyzer-contact)
  "Our `eglot-server-programs' entry for Rust.")

(defun my/ra--remote-p ()
  "Non-nil if this buffer's file should be analyzed on the remote host."
  (and my/rust-analyzer-remote-host
       buffer-file-name
       (file-in-directory-p buffer-file-name
                            (expand-file-name my/rust-analyzer-sync-root))))

(defun my/ra--to-remote (path)
  "Translate local PATH under the sync root to the remote host's path."
  (let ((root (file-name-as-directory (expand-file-name my/rust-analyzer-sync-root)))
        (full (expand-file-name path)))
    (if (string-prefix-p root full)
        (concat (file-name-as-directory my/rust-analyzer-remote-root)
                (substring full (length root)))
      path)))

(defun my/ra--to-local (path)
  "Translate PATH under the remote root back to the local sync root."
  (let ((root (file-name-as-directory my/rust-analyzer-remote-root)))
    (if (string-prefix-p root path)
        (concat (file-name-as-directory (expand-file-name my/rust-analyzer-sync-root))
                (substring path (length root)))
      path)))

(defun my/ra--path-to-uri (orig path &rest args)
  "Around advice: send the remote path for Rust files in synced projects."
  (apply orig
         (if (and (stringp path)
                  my/rust-analyzer-remote-host
                  (derived-mode-p 'rust-mode 'rust-ts-mode 'rustic-mode))
             (my/ra--to-remote path)
           path)
         args))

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

(defun my/ra--prefer-entry ()
  "Put our entry first in `eglot-server-programs'.
rustic or Doom may add their own rust-analyzer entry after ours, and Eglot
uses the first match."
  (when (boundp 'eglot-server-programs)
    (setq eglot-server-programs
          (cons my/ra--server-entry
                (delete my/ra--server-entry eglot-server-programs)))))

(defun my/ra--uri-to-path (orig &rest args)
  "Around advice: map server paths back to local files, or to TRAMP.
Paths under the remote root become local synced files.  Other paths that
exist only on the server (.cargo, .rustup) open through TRAMP."
  (let ((path (apply orig args)))
    (cond
     ((not (and my/rust-analyzer-remote-host (stringp path))) path)
     ((file-remote-p path) path)
     ((string-prefix-p (file-name-as-directory my/rust-analyzer-remote-root) path)
      (my/ra--to-local path))
     ((and my/rust-analyzer-tramp-deps
           (string-match-p "/\\.\\(cargo\\|rustup\\)/" path)
           (not (file-exists-p path)))
      (format "/ssh:%s:%s" my/rust-analyzer-remote-host path))
     (t path))))

(defun my/rust-maybe-eglot-ensure ()
  "Start Eglot automatically for projects that live on the remote analyzer."
  (when (my/ra--remote-p)
    (require 'eglot)
    (my/ra--prefer-entry)
    (eglot-ensure)))

(after! eglot
  (my/ra--prefer-entry)
  (setq eglot-autoshutdown t)
  (when my/rust-analyzer-remote-host
    ;; Run clippy inside rust-analyzer on the server, not cargo locally.
    (setq-default eglot-workspace-configuration
                  '(:rust-analyzer (:check (:command "clippy"
                                            :allTargets :json-false))))
    (advice-add (if (fboundp 'eglot-uri-to-path)
                    'eglot-uri-to-path
                  'eglot--uri-to-path)
                :around #'my/ra--uri-to-path)
    (advice-add (if (fboundp 'eglot-path-to-uri)
                    'eglot-path-to-uri
                  'eglot--path-to-uri)
                :around #'my/ra--path-to-uri)))

;; A manual `M-x eglot' should also see our entry first.
(advice-add 'eglot :before (lambda (&rest _) (my/ra--prefer-entry)))

(add-hook 'rustic-mode-local-vars-hook #'my/rust-maybe-eglot-ensure 'append)

(provide 'lsp-remote)
;;; lsp-remote.el ends here
