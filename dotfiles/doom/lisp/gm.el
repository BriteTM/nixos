;;; gm.el --- Native Emacs frontend for gmcli (Google Messages) -*- lexical-binding: t; -*-

(require 'json)
(require 'tabulated-list)

(defgroup gm nil
  "Google Messages frontend via gmcli."
  :group 'applications)

(defcustom gm-ssh-host "chasm"
  "SSH host (from ~/.ssh/config) where gmcli runs."
  :type 'string)

(defcustom gm-remote-bin "~/.local/bin/gmcli"
  "Path to gmcli binary on the remote host."
  :type 'string)

(defcustom gm-media-cache-dir "/tmp/gm-media/"
  "Local directory for caching downloaded images."
  :type 'directory)

(defcustom gm-image-max-width 420
  "Maximum pixel width for inline images."
  :type 'integer)

(defvar-local gm--conv-id nil)
(defvar-local gm--conv-name nil)

;;; --- Remote execution helpers ---

(defun gm--ssh-cmd-async (remote-cmd callback)
  "Run REMOTE-CMD asynchronously on `gm-ssh-host', calling CALLBACK with stdout."
  (let ((out-buf (generate-new-buffer " *gm-ssh-out*")))
    (make-process
     :name "gm-ssh"
     :buffer out-buf
     :command (list "ssh" gm-ssh-host remote-cmd)
     :sentinel
     (lambda (proc _event)
       (when (memq (process-status proc) '(exit signal))
         (let ((exit-code (process-exit-status proc))
               (output (with-current-buffer out-buf (buffer-string))))
           (kill-buffer out-buf)
           (if (zerop exit-code)
               (when callback (funcall callback output))
             (message "gmcli failed (%d): %s" exit-code (string-trim output)))))))))

(defun gm--json-cmd-async (args callback)
  "Run gmcli with --json and ARGS asynchronously, passing parsed JSON to CALLBACK."
  (gm--ssh-cmd-async
   (format "%s --json %s" gm-remote-bin args)
   (lambda (out)
     (let ((data (json-parse-string out
                                    :object-type 'hash-table
                                    :array-type 'list
                                    :null-object nil
                                    :false-object nil)))
       (when callback (funcall callback data))))))

(defun gm--ssh-cmd (remote-cmd)
  "Run REMOTE-CMD on `gm-ssh-host' and return stdout as a string."
  (with-temp-buffer
    (let ((exit-code (call-process "ssh" nil t nil gm-ssh-host remote-cmd)))
      (unless (zerop exit-code)
        (error "gmcli failed (%d): %s" exit-code (string-trim (buffer-string))))
      (buffer-string))))

(defun gm--json-cmd (args)
  "Run gmcli with --json and ARGS, returning parsed JSON (hash-tables/vectors)."
  (let* ((cmd (format "%s --json %s" gm-remote-bin args))
         (out (gm--ssh-cmd cmd)))
    (json-parse-string out :object-type 'hash-table :array-type 'list :null-object nil :false-object nil)))

(defun gm--format-time (ms)
  "Format epoch milliseconds MS into a readable timestamp."
  (if (and ms (> ms 0))
      (format-time-string "%Y-%m-%d %H:%M" (seconds-to-time (/ ms 1000.0)))
    ""))

;;; --- Media download & inline rendering ---

(defun gm--fetch-media (message-id)
  "Download media for MESSAGE-ID via gmcli and cache locally. Return local path."
  (make-directory gm-media-cache-dir t)
  (let* ((local-path (expand-file-name message-id gm-media-cache-dir))
         (remote-tmp (format "/tmp/gm-media-%s" message-id)))
    (unless (file-exists-p local-path)
      ;; Download & decrypt on Chasm, then stream bytes back over SSH
      (gm--ssh-cmd (format "%s media download --message %s --out %s"
                           gm-remote-bin
                           (shell-quote-argument message-id)
                           (shell-quote-argument remote-tmp)))
      (with-temp-file local-path
        (set-buffer-multibyte nil)
        (let ((coding-system-for-read 'binary)
              (coding-system-for-write 'binary))
          (call-process "ssh" nil t nil gm-ssh-host
                        (format "cat %s && rm -f %s"
                                (shell-quote-argument remote-tmp)
                                (shell-quote-argument remote-tmp))))))
    local-path))

(defun gm-insert-media-at-point ()
  "Download and display inline image for the message at point."
  (interactive)
  (let ((msg-id (get-text-property (point) 'gm-message-id)))
    (unless msg-id
      (user-error "No message at point"))
    (message "Downloading media for message %s..." msg-id)
    (let* ((file (gm--fetch-media msg-id))
           (img (create-image file nil nil :max-width gm-image-max-width))
           (inhibit-read-only t))
      (save-excursion
        (end-of-line)
        (insert "\n")
        (insert-image img "[image]")
        (insert "\n")))))

;;; --- Chat list mode (*gm-chats*) ---

;;;###autoload
(defun gm--open-sidebar ()
  "Open or focus the `*gm-chats*' left sidebar."
  (let* ((buf (get-buffer-create "*gm-chats*"))
         (win (display-buffer-in-side-window
               buf
               '((side . left)
                 (slot . 0)
                 (window-width . 32)
                 (window-parameters . ((no-delete-other-windows . t)))))))
    (select-window win)
    (unless (derived-mode-p 'gm-chats-mode)
      (gm-chats-mode))
    (set-window-dedicated-p win t)
    (gm-chats-refresh)))

;;;###autoload
(defun gm-chats ()
  "Toggle a dedicated Google Messages workspace with the chat sidebar."
  (interactive)
  (if (fboundp '+workspace-switch)
      (if (string= (+workspace-current-name) "messages")
          (+workspace/other)
        (+workspace-switch "messages" t)
        (gm--open-sidebar))
    (gm--open-sidebar)))
(defun gm--system-noise-p (body)
  "Return non-nil if BODY is a synthetic Google Messages status line."
  (or (string-prefix-p "RCS chat with " body)
      (string-prefix-p "Texting with " body)))

(defun gm--sender-label (msg pmap)
  "Resolve a readable sender label for MSG using PMAP."
  (if (gethash "is_from_me" msg)
      "You"
    (let* ((sender-id (gethash "sender_id" msg))
           (mapped (and sender-id (cdr (assoc sender-id pmap))))
           (clean (and mapped (string-trim mapped)))
           (raw-id (and sender-id (string-trim sender-id))))
      (cond
       ((and clean (not (string-empty-p clean))) clean)
       ((and raw-id (string-match-p "\\`[0-9]+\\'" raw-id) (<= (length raw-id) 6))
        (format "Shortcode %s" raw-id))
       ((and raw-id (not (string-empty-p raw-id))) raw-id)
       (t "SMS/System")))))

(defun gm-chat-refresh ()
  "Reload messages for the current conversation buffer asynchronously."
  (interactive)
  (unless gm--conv-id (user-error "Not in a GM chat buffer"))
  (let ((buf (current-buffer))
        (conv-id gm--conv-id)
        (conv-name gm--conv-name))
    (gm--json-cmd-async
     (format "chats show %s --limit 40" (shell-quote-argument conv-id))
     (lambda (data)
       (when (buffer-live-p buf)
         (with-current-buffer buf
           (let* ((conv (gethash "conversation" data))
                  (msgs (gethash "messages" data))
                  (pmap (gm--participant-map conv))
                  (inhibit-read-only t))
             (erase-buffer)
             (insert (propertize
                      (format " %s  ·  [r] reply  [g] refresh  [d] media\n" conv-name)
                      'face 'gm-header-face))
             (insert (propertize (make-string 60 ?─) 'face 'gm-timestamp-face) "\n\n")
             (dolist (m msgs)
               (let* ((msg-id (gethash "message_id" m))
                      (from-me (gethash "is_from_me" m))
                      (sender (gm--sender-label m pmap))
                      (ts (gm--format-time (gethash "timestamp_ms" m)))
                      (body (or (gethash "body" m) ""))
                      (has-media (or (gethash "media_id" m)
                                     (gethash "mime_type" m)
                                     (string-empty-p (string-trim body)))))
                 (unless (gm--system-noise-p body)
                   (let ((start (point)))
                     (insert (propertize sender 'face (if from-me 'gm-me-face 'gm-them-face))
                             "  "
                             (propertize ts 'face 'gm-timestamp-face)
                             "\n")
                     (unless (string-empty-p (string-trim body))
                       (insert "  " body "\n"))
                     (when has-media
                       (insert "  " (propertize "[media: press 'd' to load]" 'face 'gm-media-face) "\n"))
                     (insert "\n")
                     (put-text-property start (point) 'gm-message-id msg-id)))))
             (goto-char (point-max)))))))))

(defun gm-open-chat (conv-id conv-name)
  "Open a chat buffer for CONV-ID named CONV-NAME in the main window."
  (let ((buf (get-buffer-create (format "*gm-chat: %s*" conv-name))))
    (pop-to-buffer buf '((display-buffer-reuse-window
                          display-buffer-use-some-window)))
    (unless (derived-mode-p 'gm-chat-mode)
      (gm-chat-mode))
    (setq gm--conv-id conv-id
          gm--conv-name conv-name)
    (gm-chat-refresh)))

(defun gm-open-chat-at-point ()
  "Open the conversation on the current line."
  (interactive)
  (let* ((id (tabulated-list-get-id))
         (entry (tabulated-list-get-entry))
         (name (and entry (aref entry 0))))
    (unless id (user-error "No conversation at point"))
    (gm-open-chat id name)))

;;; --- Conversation buffer mode (*gm-chat: <Name>*) ---

(defface gm-composer-border-face
  '((t :inherit font-lock-comment-face))
  "Face for composer separator line.")

(defvar-local gm--target-chat-buf nil)
(defvar-local gm--target-conv-id nil)
(defvar-local gm--target-conv-name nil)

(defvar gm-compose-mode-map
  (let ((map (make-sparse-keymap)))
    (set-keymap-parent map text-mode-map)
    (define-key map (kbd "RET") #'gm-compose-send)
    (define-key map (kbd "<return>") #'gm-compose-send)
    (define-key map (kbd "S-RET") #'newline)
    (define-key map (kbd "<S-return>") #'newline)
    (define-key map (kbd "C-j") #'newline)
    (define-key map (kbd "C-c C-k") #'gm-compose-cancel)
    map))

(defun gm-compose-cancel ()
  "Close the compose window without sending."
  (interactive)
  (let ((win (selected-window)))
    (kill-buffer (current-buffer))
    (when (window-live-p win)
      (delete-window win))))

(defun gm-compose-send ()
  "Send the current compose buffer text asynchronously and clear the input box."
  (interactive)
  (unless gm--target-conv-id
    (user-error "No target conversation bound"))
  (let* ((raw-text (buffer-substring-no-properties (point-min) (point-max)))
         (text (string-trim raw-text))
         (comp-buf (current-buffer))
         (chat-buf gm--target-chat-buf)
         (conv-id gm--target-conv-id))
    (when (string-empty-p text)
      (user-error "Cannot send an empty message"))
    (erase-buffer)
    (message "Sending...")
    (gm--ssh-cmd-async
     (format "%s --read-only=false send text --to %s --message %s"
             gm-remote-bin
             (shell-quote-argument conv-id)
             (shell-quote-argument text))
     (lambda (_out)
       (message "Sent.")
       (when (buffer-live-p chat-buf)
         (with-current-buffer chat-buf
           (gm-chat-refresh)))
       (when (buffer-live-p comp-buf)
         (with-current-buffer comp-buf
           (goto-char (point-max))))))))

(defvar gm-chat-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "g") #'gm-chat-refresh)
    (define-key map (kbd "r") #'gm-chat-send)
    (define-key map (kbd "i") #'gm-chat-send)
    (define-key map (kbd "d") #'gm-insert-media-at-point)
    (define-key map (kbd "q") #'quit-window)
    map))

(define-derived-mode gm-chat-mode special-mode "GM-Chat"
  "Major mode for reading and replying to a Google Messages conversation."
  (display-line-numbers-mode -1)
  (visual-line-mode 1))

(define-derived-mode gm-compose-mode text-mode "GM-Compose"
  "Major mode for composing a Google Messages reply."
  (display-line-numbers-mode -1)
  (visual-line-mode 1))

(add-hook 'gm-compose-mode-hook
          (lambda ()
            (when (boundp 'evil-insert-state-local-map)
              (define-key evil-insert-state-local-map (kbd "RET") #'gm-compose-send)
              (define-key evil-insert-state-local-map (kbd "<return>") #'gm-compose-send))
            (when (boundp 'evil-normal-state-local-map)
              (define-key evil-normal-state-local-map (kbd "RET") #'gm-compose-send)
              (define-key evil-normal-state-local-map (kbd "<return>") #'gm-compose-send))))

(defun gm--participant-map (conv)
  "Build an alist of (id . name) from CONV's participants_json."
  (let ((raw (gethash "participants_json" conv)))
    (when (and raw (not (string-empty-p raw)))
      (mapcar (lambda (p)
                (cons (gethash "id" p)
                      (or (gethash "name" p) (gethash "formatted_number" p) "Unknown")))
              (json-parse-string raw :object-type 'hash-table :array-type 'list)))))

(defun gm-chat-send ()
  "Open or focus a message box below the current conversation."
  (interactive)
  (unless gm--conv-id
    (user-error "Not in a GM chat buffer"))
  (let* ((chat-buf (current-buffer))
         (conv-id gm--conv-id)
         (conv-name gm--conv-name)
         (comp-buf (get-buffer-create (format "*gm-compose: %s*" conv-name)))
         (win (or (get-buffer-window comp-buf)
                  (split-window (selected-window) -5 'below))))
    (select-window win)
    (switch-to-buffer comp-buf)
    (set-window-dedicated-p win t)
    (gm-compose-mode)
    (setq gm--target-chat-buf chat-buf
          gm--target-conv-id conv-id
          gm--target-conv-name conv-name)
    (when (fboundp 'evil-insert-state)
      (evil-insert-state))
    (goto-char (point-max))
    (message "Type message, RET to send, S-RET for newline, C-c C-k to cancel")))

;;; --- Push-based DB watcher & desktop notifications ---

(require 'notifications)

(defvar gm--watch-proc nil)
(defvar gm--watch-debounce nil)
(defvar gm--last-seen (make-hash-table :test 'equal))
(defvar gm--watch-initialized nil)

(defun gm--check-updates ()
  "Fetch recent chats asynchronously, notify on new unreads, and refresh open buffers."
  (gm--json-cmd-async
   "chats list --limit 15"
   (lambda (chats)
     (let ((saw-new nil))
       (dolist (c chats)
         (let* ((id (gethash "conversation_id" c))
                (name (or (gethash "name" c) "Unknown"))
                (ts (or (gethash "last_message_time_ms" c) 0))
                (unread (gethash "unread" c))
                (prev (gethash id gm--last-seen)))
           (when (and gm--watch-initialized (or (null prev) (> ts prev)))
             (setq saw-new t)
             (when unread
               (notifications-notify
                :title (format "Messages: %s" name)
                :body "New message"
                :app-name "gmcli"
                :urgency 'normal))
             (let ((chat-buf (get-buffer (format "*gm-chat: %s*" name))))
               (when (buffer-live-p chat-buf)
                 (with-current-buffer chat-buf
                   (gm-chat-refresh)))))
           (puthash id ts gm--last-seen)))
       (when (and saw-new (get-buffer "*gm-chats*"))
         (gm-chats-refresh))
       (setq gm--watch-initialized t)))))

(defun gm--watch-filter (_proc output)
  "Handle inotifywait output from Chasm with a 1-second debounce."
  (when (string-match-p "\\.db" output)
    (when gm--watch-debounce (cancel-timer gm--watch-debounce))
    (setq gm--watch-debounce (run-with-timer 1 nil #'gm--check-updates))))

;;;###autoload
(define-minor-mode gm-watch-mode
  "Watch Chasm's gmcli SQLite store over SSH for instant notifications and auto-refresh."
  :global t
  :lighter " GM"
  (if gm-watch-mode
      (progn
        (setq gm--watch-initialized nil)
        (clrhash gm--last-seen)
        (gm--check-updates) ; seed initial timestamps
        (when (process-live-p gm--watch-proc)
          (delete-process gm--watch-proc))
        (setq gm--watch-proc
              (make-process
               :name "gm-watch"
               :buffer nil
               :command (list "ssh" gm-ssh-host
                              "inotifywait -m -q -e modify,close_write --format '%f' ~/.local/state/gmcli")
               :filter #'gm--watch-filter
               :noquery t)))
    (when gm--watch-debounce
      (cancel-timer gm--watch-debounce)
      (setq gm--watch-debounce nil))
    (when (process-live-p gm--watch-proc)
      (delete-process gm--watch-proc)
      (setq gm--watch-proc nil))))

;;; --- Faces ---

(defface gm-header-face
  '((t :inherit bold :extend t))
  "Face for conversation header line.")

(defface gm-me-face
  '((t :inherit font-lock-keyword-face :weight bold))
  "Face for outgoing messages.")

(defface gm-them-face
  '((t :inherit font-lock-function-name-face :weight bold))
  "Face for incoming senders.")

(defface gm-timestamp-face
  '((t :inherit shadow))
  "Face for message timestamps.")

(defface gm-media-face
  '((t :inherit link :underline t))
  "Face for media attachment indicators.")

;;; --- Chat list mode (*gm-chats*) ---

(defvar gm-chats-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "RET") #'gm-open-chat-at-point)
    (define-key map (kbd "g") #'gm-chats-refresh)
    map))

(define-derived-mode gm-chats-mode tabulated-list-mode "GM-Chats"
  "Major mode for listing Google Messages conversations."
  (setq tabulated-list-format [("!" 2 t)
                               ("Conversation" 26 t)]
        tabulated-list-padding 1
        tabulated-list-sort-key nil)
  (tabulated-list-init-header))

(defun gm-chats-refresh ()
  "Fetch and display the conversation list asynchronously."
  (interactive)
  (let ((buf (get-buffer "*gm-chats*")))
    (gm--json-cmd-async
     "chats list --limit 50"
     (lambda (chats)
       (when (buffer-live-p buf)
         (with-current-buffer buf
           (setq tabulated-list-entries
                 (mapcar (lambda (c)
                           (let* ((id (gethash "conversation_id" c))
                                  (raw-name (string-trim (or (gethash "name" c) "")))
                                  (name (if (string-empty-p raw-name) "(Unnamed)" raw-name))
                                  (unread (if (gethash "unread" c)
                                              (propertize "●" 'face 'gm-me-face)
                                            " ")))
                             (list id (vector unread name))))
                         chats))
           (tabulated-list-print t)))))))
(provide 'gm)
;;; gm.el ends here
