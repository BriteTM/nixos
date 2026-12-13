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

(defvar gm-chats-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "RET") #'gm-open-chat-at-point)
    (define-key map (kbd "g") #'gm-chats-refresh)
    map))

(define-derived-mode gm-chats-mode tabulated-list-mode "GM-Chats"
  "Major mode for listing Google Messages conversations."
  (setq tabulated-list-format [("Name" 22 t)
                               ("Unread" 2 t)
                               ("Last Activity" 16 t)]
        tabulated-list-padding 2)
  (tabulated-list-init-header))

(defun gm-chats-refresh ()
  "Fetch and display the conversation list."
  (interactive)
  (let ((chats (gm--json-cmd "chats list --limit 50")))
    (setq tabulated-list-entries
          (mapcar (lambda (c)
                    (let ((id (gethash "conversation_id" c))
                          (name (or (gethash "name" c) "(No Name)"))
                          (unread (if (gethash "unread" c) "*" ""))
                          (ts (gm--format-time (gethash "last_message_time_ms" c))))
                      (list id (vector name unread ts))))
                  chats))
    (tabulated-list-print t)))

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
  (visual-line-mode 1))

(defun gm--participant-map (conv)
  "Build an alist of (id . name) from CONV's participants_json."
  (let ((raw (gethash "participants_json" conv)))
    (when (and raw (not (string-empty-p raw)))
      (mapcar (lambda (p)
                (cons (gethash "id" p)
                      (or (gethash "name" p) (gethash "formatted_number" p) "Unknown")))
              (json-parse-string raw :object-type 'hash-table :array-type 'list)))))

(defun gm-chat-refresh ()
  "Reload messages for the current conversation buffer."
  (interactive)
  (unless gm--conv-id (user-error "Not in a GM chat buffer"))
  (let* ((data (gm--json-cmd (format "chats show %s --limit 40" (shell-quote-argument gm--conv-id))))
         (conv (gethash "conversation" data))
         (msgs (gethash "messages" data))
         (pmap (gm--participant-map conv))
         (inhibit-read-only t))
    (erase-buffer)
    (insert (propertize (format "=== %s (ID: %s) ===  [r/i: reply | g: refresh | d: load image]\n\n"
                                gm--conv-name gm--conv-id)
                        'face 'bold))
    (dolist (m msgs)
      (let* ((msg-id (gethash "message_id" m))
             (from-me (gethash "is_from_me" m))
             (sender-id (gethash "sender_id" m))
             (sender (if from-me "Me" (or (cdr (assoc sender-id pmap)) sender-id)))
             (ts (gm--format-time (gethash "timestamp_ms" m)))
             (body (or (gethash "body" m) ""))
             (has-media (or (gethash "media_id" m)
                            (gethash "mime_type" m)
                            (string-empty-p (string-trim body))))
             (start (point)))
        (insert (propertize (format "[%s] " ts) 'face 'shadow))
        (insert (propertize (format "%s: " sender)
                            'face (if from-me 'font-lock-keyword-face 'font-lock-function-name-face)))
        (insert body)
        (when has-media
          (insert (propertize " [media: press 'd' to load]" 'face 'link)))
        (insert "\n")
        (put-text-property start (point) 'gm-message-id msg-id)))
    (goto-char (point-max))))

(defun gm-chat-send (text)
  "Send TEXT to the current conversation."
  (interactive (list (read-string (format "Send to %s: " gm--conv-name))))
  (when (string-empty-p (string-trim text))
    (user-error "Empty message canceled"))
  (gm--ssh-cmd (format "%s --read-only=false send text --to %s --message %s"
                       gm-remote-bin
                       (shell-quote-argument gm--conv-id)
                       (shell-quote-argument text)))
  (gm-chat-refresh))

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
;;; --- Background polling & desktop notifications ---

(require 'notifications)

(defcustom gm-poll-interval 15
  "Seconds between background checks for new messages."
  :type 'integer)

(defvar gm--poll-timer nil)
(defvar gm--last-seen (make-hash-table :test 'equal))
(defvar gm--poll-initialized nil)

(defun gm--poll-once ()
  "Check for new unread messages asynchronously and send notifications."
  (gm--ssh-cmd-async
   (format "%s --json chats list --limit 15" gm-remote-bin)
   (lambda (out)
     (condition-case nil
         (let ((chats (json-parse-string out
                                         :object-type 'hash-table
                                         :array-type 'list
                                         :null-object nil
                                         :false-object nil)))
           (dolist (c chats)
             (let* ((id (gethash "conversation_id" c))
                    (name (or (gethash "name" c) "Unknown"))
                    (ts (or (gethash "last_message_time_ms" c) 0))
                    (unread (gethash "unread" c))
                    (prev (gethash id gm--last-seen)))
               (when (and gm--poll-initialized unread (or (null prev) (> ts prev)))
                 (notifications-notify
                  :title (format "Messages: %s" name)
                  :body "New message"
                  :app-name "gmcli"
                  :urgency 'normal)
                 (let ((chat-buf (get-buffer (format "*gm-chat: %s*" name))))
                   (when (buffer-live-p chat-buf)
                     (with-current-buffer chat-buf
                       (gm-chat-refresh)))))
               (puthash id ts gm--last-seen)))
           (setq gm--poll-initialized t))
       (error nil)))))

;;;###autoload
(define-minor-mode gm-notify-mode
  "Poll `gmcli' in the background and send desktop notifications for new messages."
  :global t
  :lighter " GM"
  (if gm-notify-mode
      (progn
        (setq gm--poll-initialized nil)
        (clrhash gm--last-seen)
        (when gm--poll-timer (cancel-timer gm--poll-timer))
        (setq gm--poll-timer (run-with-timer 1 gm-poll-interval #'gm--poll-once)))
    (when gm--poll-timer
      (cancel-timer gm--poll-timer)
      (setq gm--poll-timer nil))))

(provide 'gm)
;;; gm.el ends here
