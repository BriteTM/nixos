;;; lisp/dape-probe-rs.el -*- lexical-binding: t; -*-

(defun dape-probe-rs--find-executable (cwd)
  "Run `cargo build' in CWD and extract the compiled ELF path from Cargo's JSON output."
  (let* ((default-directory cwd)
         (output (shell-command-to-string "cargo build --message-format=json"))
         (executable nil))
    (dolist (line (split-string output "\n" t))
      (when (string-prefix-p "{" line)
        (let* ((json (ignore-errors (json-parse-string line :object-type 'alist)))
               (exe (alist-get 'executable json)))
          (when (and exe (not (eq exe :null)))
            (setq executable exe)))))
    (or executable
        (user-error "dape-probe-rs: Build failed or no executable produced. Run `SPC c c` to see compiler errors"))))

(defun dape-probe-rs--resolve-config (config)
  "Dynamically populate :cwd and :programBinary for `dape' using Cargo."
  (let* ((root (expand-file-name
                (or (locate-dominating-file default-directory "Cargo.toml")
                    default-directory)))
         (binary (dape-probe-rs--find-executable root))
         (new-config (copy-sequence config)))
    (setq new-config (plist-put new-config :cwd root))
    (plist-put new-config :coreConfigs
               (vector (list :coreIndex 0 :programBinary binary)))))

(after! dape
  (add-to-list 'dape-configs
               `(probe-rs-esp32c3
                 modes (rust-mode rustic-mode rust-ts-mode)
                 fn dape-probe-rs--resolve-config
                 command "probe-rs"
                 command-args ("dap-server" "--port" :autoport)
                 port :autoport
                 :type "probe-rs-debug"
                 :request "launch"
                 :chip "esp32c3"
                 :flashingConfig (:flashingEnabled t
                                  :haltAfterReset t))))

(provide 'dape-probe-rs)
