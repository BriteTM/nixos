;;; gm.el --- Native Emacs frontend for gmcli (Google Messages) -*- lexical-binding: t; -*-

;; Package-Requires: ((emacs "28.1"))

;;; Commentary:

;; A chat-app style frontend for gmcli:
;;
;;   - a left sidebar of conversations (avatar badges, unread dots, times)
;;   - chat buffers with message bubbles, grouped by sender, with date
;;     separators, a pinned header and inline images
;;   - a compose box with a placeholder and a pinned header
;;
;; M-x gm-chats      open the messenger
;; M-x gm-watch-mode live updates and desktop notifications

;;; Code:

(require 'json)
(require 'seq)
(require 'subr-x)
(require 'time-date)
(require 'notifications)
(require 'xml)

(defgroup gm nil
  "Google Messages frontend via gmcli."
  :group 'applications)

;;; --- Options ---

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

(defcustom gm-sidebar-width 34
  "Width in columns of the conversation sidebar."
  :type 'integer)

(defcustom gm-sidebar-line-spacing 0.3
  "Extra line spacing in the sidebar, or nil for none."
  :type '(choice (const :tag "None" nil) number))

(defcustom gm-bubble-max-width 56
  "Maximum text width, in columns, of a message bubble."
  :type 'integer)

(defcustom gm-group-gap-seconds 300
  "Messages from one sender closer together than this share a group."
  :type 'integer)

(defcustom gm-compose-height 6
  "Total height in lines of the compose window, header line included."
  :type 'integer)

;;; --- Faces ---
;; Bubble colours only set a background, so text keeps the theme's
;; foreground.  Override these in your theme if you want different tints.

(defface gm-bubble-me
  '((((class color) (background dark))  :background "#2b4c7e")
    (((class color) (background light)) :background "#cfe0ff"))
  "Face for your own message bubbles.")

(defface gm-bubble-them
  '((((class color) (background dark))  :background "#2a2d34")
    (((class color) (background light)) :background "#e8eaf0"))
  "Face for other people's message bubbles.")

(defface gm-header-face
  '((t :inherit bold))
  "Face for conversation titles.")

(defface gm-me-face
  '((t :inherit font-lock-keyword-face :weight bold))
  "Accent face (unread markers).")

(defface gm-them-face
  '((t :inherit font-lock-function-name-face :weight bold))
  "Face for incoming sender names.")

(defface gm-sender-face
  '((t :inherit gm-them-face))
  "Face for the sender line above a group of bubbles.")

(defface gm-timestamp-face
  '((t :inherit shadow))
  "Face for message timestamps.")

(defface gm-date-face
  '((t :inherit shadow))
  "Face for date separators.")

(defface gm-hint-face
  '((t :inherit shadow))
  "Face for key hints and placeholders.")

(defface gm-media-face
  '((t :inherit link))
  "Face for media attachment buttons.")

(defface gm-unread-face
  '((t :inherit bold))
  "Face for the name of a conversation with unread messages.")

(defface gm-unread-dot-face
  '((t :inherit gm-me-face))
  "Face for the unread dot.")

(defface gm-composer-border-face
  '((t :inherit font-lock-comment-face))
  "Face for composer separator line.")

(defconst gm--avatar-colors
  '("#8ab4f8" "#f28b82" "#81c995" "#fdd663"
    "#c58af9" "#78d9ec" "#ff8bcb" "#fcad70")
  "Badge backgrounds; one is picked per conversation name.")

;;; --- State ---

(defvar-local gm--conv-id nil)
(defvar-local gm--conv-name nil)
(defvar-local gm--chat-data nil
  "Last parsed `chats show' payload for this chat buffer.")
(defvar-local gm--render-width nil
  "Window width the chat buffer was last rendered for.")
(defvar-local gm--target-chat-buf nil)
(defvar-local gm--target-conv-id nil)
(defvar-local gm--target-conv-name nil)
(defvar-local gm--placeholder-ov nil)

;;; --- Remote execution helpers ---

(defun gm--ssh-cmd-async (remote-cmd callback)
  "Run REMOTE-CMD asynchronously on `gm-ssh-host', calling CALLBACK with stdout.
Stderr is captured separately so ssh warnings cannot corrupt the JSON."
  (let* ((out-buf (generate-new-buffer " *gm-ssh-out*"))
         (err-buf (generate-new-buffer " *gm-ssh-err*"))
         ;; Own the stderr pipe and mark it noquery.  With a plain :stderr
         ;; buffer Emacs makes a hidden pipe process that may still be alive
         ;; when the sentinel kills its buffer, which pops up a blocking
         ;; "has a running process; kill it?" prompt inside the sentinel.
         (err-proc (make-pipe-process :name "gm-ssh-stderr"
                                      :buffer err-buf
                                      :noquery t)))
    (make-process
     :name "gm-ssh"
     :buffer out-buf
     :stderr err-proc
     :noquery t
     :command (list "ssh" "-o" "LogLevel=ERROR" gm-ssh-host remote-cmd)
     :sentinel
     (lambda (proc _event)
       (when (memq (process-status proc) '(exit signal))
         (let ((exit-code (process-exit-status proc)))
           (when (and (not (zerop exit-code)) (process-live-p err-proc))
             (accept-process-output err-proc 0.05)) ; flush pending stderr
           (let ((output (with-current-buffer out-buf (buffer-string)))
                 (errput (with-current-buffer err-buf (buffer-string))))
             (when (process-live-p err-proc) (delete-process err-proc))
             (kill-buffer out-buf)
             (kill-buffer err-buf)
             (if (zerop exit-code)
                 (when callback (funcall callback output))
               (message "gmcli failed (%d): %s" exit-code
                        (string-trim (concat errput output)))))))))))

(defun gm--json-cmd-async (args callback)
  "Run gmcli with --json and ARGS asynchronously, passing parsed JSON to CALLBACK."
  (gm--ssh-cmd-async
   (format "%s --json %s" gm-remote-bin args)
   (lambda (out)
     (let ((trimmed (string-trim out)))
       (if (string-empty-p trimmed)
           (message "gmcli returned empty output for: %s" args)
         (condition-case err
             (let ((data (json-parse-string trimmed
                                            :object-type 'hash-table
                                            :array-type 'list
                                            :null-object nil
                                            :false-object nil)))
               (when callback (funcall callback data)))
           (json-parse-error
            (message "gmcli JSON parse error (%s): %s"
                     (error-message-string err)
                     (truncate-string-to-width trimmed 120)))))))))

(defun gm--ssh-cmd (remote-cmd)
  "Run REMOTE-CMD on `gm-ssh-host' and return stdout as a string."
  (with-temp-buffer
    (let ((exit-code (call-process "ssh" nil t nil gm-ssh-host remote-cmd)))
      (unless (zerop exit-code)
        (error "gmcli failed (%d): %s" exit-code (string-trim (buffer-string))))
      (buffer-string))))

;;; --- Time helpers ---

(defun gm--ms-to-time (ms)
  "Convert epoch milliseconds MS to a time value."
  (/ (or ms 0) 1000.0))

(defun gm--format-time (ms)
  "Format epoch milliseconds MS into a readable timestamp."
  (if (and ms (> ms 0))
      (format-time-string "%Y-%m-%d %H:%M" (gm--ms-to-time ms))
    ""))

(defun gm--clock (ms)
  "Format MS as HH:MM."
  (format-time-string "%H:%M" (gm--ms-to-time ms)))

(defun gm--day-key (ms)
  "Return a calendar-day key for MS."
  (format-time-string "%Y-%m-%d" (gm--ms-to-time ms)))

(defun gm--days-ago (ms)
  "Number of calendar days between MS and now."
  (- (time-to-days (current-time)) (time-to-days (gm--ms-to-time ms))))

(defun gm--relative-time (ms)
  "Short, sidebar-friendly time for MS: 18:43, Yest, Mon, Dec 3."
  (if (not (and ms (> ms 0)))
      ""
    (let ((then (gm--ms-to-time ms))
          (days (gm--days-ago ms)))
      (cond ((<= days 0) (format-time-string "%H:%M" then))
            ((= days 1) "Yest")
            ((< days 7) (format-time-string "%a" then))
            ((string= (format-time-string "%Y" then) (format-time-string "%Y"))
             (format-time-string "%b %-d" then))
            (t (format-time-string "%b %Y" then))))))

(defun gm--date-label (ms)
  "Label for a date separator at MS."
  (let ((then (gm--ms-to-time ms))
        (days (gm--days-ago ms)))
    (cond ((<= days 0) "Today")
          ((= days 1) "Yesterday")
          ((< days 7) (format-time-string "%A" then))
          ((string= (format-time-string "%Y" then) (format-time-string "%Y"))
           (format-time-string "%A, %B %-d" then))
          (t (format-time-string "%B %-d, %Y" then)))))

;;; --- Small rendering helpers ---

(defun gm--initial (name)
  "First letter of NAME, or # when it has none (phone numbers)."
  (if (string-match "[[:alpha:]]" name)
      (upcase (match-string 0 name))
    "#"))

(defun gm--avatar-face (name)
  "Anonymous face for NAME's badge."
  (list :background (nth (mod (sxhash-equal name) (length gm--avatar-colors))
                         gm--avatar-colors)
        :foreground "#16181d"
        :weight 'bold))

(defun gm--avatar (name &optional as-display)
  "Return a 3-column badge for NAME.
With AS-DISPLAY, return plain spaces carrying the badge as a display
property, so overlays such as `hl-line' cannot repaint its background."
  (let ((s (propertize (format " %s " (gm--initial name))
                       'face (gm--avatar-face name))))
    (if as-display (propertize "   " 'display s) s)))

(defun gm--chat-display-name (c)
  "Display name for chat-list entry C."
  (let ((raw (string-trim (or (gethash "name" c) ""))))
    (if (string-empty-p raw) "(Unnamed)" raw)))

(defun gm--content-width (win)
  "Body width of WIN in columns, or 80 when it is not displayed."
  (if (window-live-p win) (window-body-width win) 80))

(defun gm--bubble-width (win)
  "Maximum bubble text width for WIN."
  (max 16 (min gm-bubble-max-width
               (floor (* 0.75 (gm--content-width win))))))

(defun gm--wrap-text (text width)
  "Word-wrap TEXT to WIDTH columns, keeping explicit newlines.  Return lines."
  (let (lines)
    (dolist (para (split-string text "\n"))
      (if (string-empty-p (string-trim para))
          (push "" lines)
        (let ((cur ""))
          (dolist (word (split-string para " " t))
            (while (> (string-width word) width)
              (unless (string-empty-p cur)
                (push cur lines)
                (setq cur ""))
              (let ((head (truncate-string-to-width word width)))
                (push head lines)
                (setq word (substring word (length head)))))
            (cond ((string-empty-p cur) (setq cur word))
                  ((<= (+ (string-width cur) 1 (string-width word)) width)
                   (setq cur (concat cur " " word)))
                  (t (push cur lines)
                     (setq cur word))))
          (unless (string-empty-p cur) (push cur lines)))))
    (or (nreverse lines) (list ""))))

(defun gm--right-pad (cols)
  "Whitespace that right-aligns COLS columns of text, leaving a 1-column margin."
  (propertize " " 'display `(space :align-to (- right ,(1+ cols)))))

;;; --- Media download & inline rendering ---

(defvar gm-media-button-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "RET") #'gm-insert-media-at-point)
    (define-key map [mouse-1] #'gm-media-click)
    map)
  "Keymap on the \"Load image\" button.")

(defun gm--media-path (message-id)
  "Local cache path for MESSAGE-ID."
  (expand-file-name message-id gm-media-cache-dir))

(defun gm--media-cached-p (message-id)
  "Non-nil if MESSAGE-ID's media is already cached locally."
  (let ((f (gm--media-path message-id)))
    (and (file-exists-p f)
         (> (file-attribute-size (file-attributes f)) 0))))

(defun gm--fetch-media (message-id)
  "Download media for MESSAGE-ID via gmcli and cache locally.  Return local path."
  (make-directory gm-media-cache-dir t)
  (let* ((local-path (gm--media-path message-id))
         (remote-tmp (format "/tmp/gm-media-%s" message-id)))
    (unless (gm--media-cached-p message-id)
      ;; Download & decrypt remotely, then stream the bytes back over SSH.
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
                                (shell-quote-argument remote-tmp)))))
      (unless (gm--media-cached-p message-id)
        (ignore-errors (delete-file local-path))
        (error "gm: media download produced no data")))
    local-path))

(defun gm--insert-media-row (msg-id from-me)
  "Insert the image for MSG-ID if cached, else a \"Load image\" button.
No trailing newline is inserted."
  (let ((img (and (display-graphic-p)
                  (gm--media-cached-p msg-id)
                  (condition-case nil
                      (create-image (gm--media-path msg-id) nil nil
                                    :max-width gm-image-max-width
                                    :ascent 'center)
                    (error nil)))))
    (if img
        (let ((px (ceiling (car (image-size img t)))))
          (insert (if from-me
                      (propertize " " 'display
                                  `(space :align-to (- right (,(+ px 12)))))
                    " "))
          (insert-image img "[image]"))
      (let* ((label " Load image ")
             (prefix (if from-me (gm--right-pad (string-width label)) " ")))
        (insert (propertize (concat prefix (propertize label 'face 'gm-media-face))
                            'gm-media-placeholder t
                            'gm-media-from-me from-me
                            'mouse-face 'highlight
                            'keymap gm-media-button-map
                            'help-echo "RET or click to download this image"))))))

(defun gm-insert-media-at-point ()
  "Download and display the image of the message at point, in place."
  (interactive)
  (let ((msg-id (get-text-property (point) 'gm-message-id)))
    (unless msg-id (user-error "No message at point"))
    (let* ((beg (or (previous-single-property-change
                     (min (1+ (point)) (point-max)) 'gm-message-id)
                    (point-min)))
           (end (or (next-single-property-change (point) 'gm-message-id)
                    (point-max)))
           (pos (text-property-any beg end 'gm-media-placeholder t)))
      (unless pos (user-error "No unloaded media in this message"))
      (let ((from-me (get-text-property pos 'gm-media-from-me))
            (pend (next-single-property-change pos 'gm-media-placeholder nil end))
            (inhibit-read-only t))
        (message "Downloading media for message %s..." msg-id)
        (gm--fetch-media msg-id)
        (save-excursion
          (delete-region pos pend)
          (goto-char pos)
          (gm--insert-media-row msg-id from-me)
          (put-text-property pos (point) 'gm-message-id msg-id))
        (message "")))))

(defun gm-media-click (event)
  "Load the image under the mouse EVENT."
  (interactive "e")
  (mouse-set-point event)
  (gm-insert-media-at-point))

;;; --- Participants and senders ---

(defun gm--participant-map (conv)
  "Build an alist of (id . name) from CONV's participants_json."
  (let ((raw (gethash "participants_json" conv)))
    (when (and raw (not (string-empty-p raw)))
      (mapcar (lambda (p)
                (cons (gethash "id" p)
                      (or (gethash "name" p) (gethash "formatted_number" p) "Unknown")))
              (json-parse-string raw :object-type 'hash-table :array-type 'list)))))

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

;;; --- Chat buffer rendering ---

(defun gm--same-group-p (a b)
  "Non-nil if messages A and B belong in one visual group."
  (and a b
       (eq (and (gethash "is_from_me" a) t) (and (gethash "is_from_me" b) t))
       (equal (gethash "sender_id" a) (gethash "sender_id" b))
       (let ((ta (or (gethash "timestamp_ms" a) 0))
             (tb (or (gethash "timestamp_ms" b) 0)))
         (and (string= (gm--day-key ta) (gm--day-key tb))
              (< (abs (- tb ta)) (* 1000 gm-group-gap-seconds))))))

(defun gm--insert-date-separator (ms win-width)
  "Insert a centered date separator for MS."
  (let* ((label (format " %s " (gm--date-label ms)))
         (total (min (1- win-width) 56))
         (dashes (max 2 (/ (- total (string-width label)) 2)))
         (pad (max 0 (/ (- win-width (+ (string-width label) (* 2 dashes))) 2))))
    (insert (make-string pad ?\s)
            (propertize (concat (make-string dashes ?─) label (make-string dashes ?─))
                        'face 'gm-date-face)
            "\n\n")))

(defun gm--insert-bubble (text from-me width)
  "Insert TEXT as a bubble at most WIDTH columns wide, aligned by FROM-ME."
  (let* ((face (if from-me 'gm-bubble-me 'gm-bubble-them))
         (lines (gm--wrap-text text width))
         (inner (apply #'max (mapcar #'string-width lines)))
         (bw (+ inner 2)))
    (dolist (l lines)
      (insert (if from-me (gm--right-pad bw) " ")
              (propertize (concat " " l (make-string (- inner (string-width l)) ?\s) " ")
                          'face face)
              "\n"))))

(defun gm--insert-time-line (ms from-me)
  "Insert a small timestamp line for MS, aligned by FROM-ME."
  (let ((ts (gm--clock ms)))
    (insert (if from-me (gm--right-pad (string-width ts)) "  ")
            (propertize ts 'face 'gm-timestamp-face)
            "\n")))

(defun gm--render-chat ()
  "Redraw the current chat buffer from `gm--chat-data'."
  (when gm--chat-data
    (let* ((data gm--chat-data)
           (conv (gethash "conversation" data))
           (msgs (gethash "messages" data))
           (pmap (gm--participant-map conv))
           (win (get-buffer-window (current-buffer) t))
           (total-w (gm--content-width win))
           (bw (gm--bubble-width win))
           (visible (seq-remove
                     (lambda (m) (gm--system-noise-p (or (gethash "body" m) "")))
                     msgs))
           (others (delete-dups
                    (mapcar (lambda (m) (gm--sender-label m pmap))
                            (seq-remove (lambda (m) (gethash "is_from_me" m))
                                        visible))))
           (multi (> (length others) 1))
           (conv-name (downcase (string-trim (or gm--conv-name ""))))
           (inhibit-read-only t)
           (prev nil)
           (prev-day nil)
           (rest visible))
      (setq gm--render-width total-w)
      (erase-buffer)
      (insert "\n")
      (while rest
        (let* ((m (pop rest))
               (next (car rest))
               (ts (or (gethash "timestamp_ms" m) 0))
               (day (gm--day-key ts))
               (from-me (and (gethash "is_from_me" m) t))
               (new-day (not (equal day prev-day)))
               (starts (or new-day (not (gm--same-group-p prev m))))
               (ends (not (gm--same-group-p m next)))
               (body (replace-regexp-in-string
                      "\t" "    "
                      (replace-regexp-in-string
                       "\r" "" (string-trim (or (gethash "body" m) "")))))
               (msg-id (gethash "message_id" m))
               (has-media (and msg-id
                               (or (gethash "media_id" m)
                                   (gethash "mime_type" m)
                                   (string-empty-p body))))
               (label (and (not from-me) (gm--sender-label m pmap)))
               start)
          (when new-day (gm--insert-date-separator ts total-w))
          (unless starts (insert (propertize "\n" 'face '(:height 0.3))))
          (setq start (point))
          (when (and starts label
                     (or multi (not (string= (downcase (string-trim label))
                                             conv-name))))
            (insert "  " (propertize label 'face 'gm-sender-face) "\n"))
          (unless (string-empty-p body)
            (gm--insert-bubble body from-me bw))
          (when has-media
            (gm--insert-media-row msg-id from-me)
            (insert "\n"))
          (when ends (gm--insert-time-line ts from-me))
          (when msg-id (put-text-property start (point) 'gm-message-id msg-id))
          (when ends (insert "\n"))
          (setq prev m
                prev-day day)))
      (goto-char (point-max))
      (dolist (w (get-buffer-window-list (current-buffer) nil t))
        (set-window-point w (point-max))))))

(defun gm--chat-header ()
  "Header line for chat buffers."
  (let ((name (or gm--conv-name "")))
    (concat " " (gm--avatar name) "  "
            (propertize name 'face 'gm-header-face)
            (propertize " " 'display '(space :align-to (- right 31)))
            (propertize "r reply · gr refresh · d image" 'face 'gm-hint-face))))

(defun gm--chat-resized (&rest _)
  "Re-wrap bubbles when the window width changed."
  (when (and gm--chat-data (derived-mode-p 'gm-chat-mode))
    (let ((w (gm--content-width (get-buffer-window (current-buffer) t))))
      (unless (eql w gm--render-width)
        (gm--render-chat)))))

(defun gm-chat-refresh ()
  "Reload messages for the current conversation buffer asynchronously."
  (interactive)
  (unless gm--conv-id (user-error "Not in a GM chat buffer"))
  (let ((buf (current-buffer))
        (conv-id gm--conv-id))
    (gm--json-cmd-async
     (format "chats show %s --limit 40" (shell-quote-argument conv-id))
     (lambda (data)
       (when (buffer-live-p buf)
         (with-current-buffer buf
           (setq gm--chat-data data)
           (gm--render-chat)))))))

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

;;; --- Chat mode ---

(define-derived-mode gm-chat-mode special-mode "GM-Chat"
  "Major mode for reading and replying to a Google Messages conversation."
  (display-line-numbers-mode -1)
  (visual-line-mode 1)
  (setq-local header-line-format '(:eval (gm--chat-header)))
  ;; Never paint the current-line highlight over bubble backgrounds.
  (setq-local hl-line-range-function (lambda () (cons (point) (point))))
  (add-hook 'window-size-change-functions #'gm--chat-resized nil t))

(define-key gm-chat-mode-map (kbd "g") #'gm-chat-refresh)
(define-key gm-chat-mode-map (kbd "r") #'gm-chat-send)
(define-key gm-chat-mode-map (kbd "i") #'gm-chat-send)
(define-key gm-chat-mode-map (kbd "d") #'gm-insert-media-at-point)
(define-key gm-chat-mode-map (kbd "q") #'quit-window)

;;; --- Compose box ---

(defconst gm--placeholder-string
  (let ((s (propertize "Type a message…" 'face 'gm-hint-face)))
    (put-text-property 0 1 'cursor t s)
    s)
  "Hint shown in an empty compose buffer.")

(defun gm--compose-update-placeholder (&rest _)
  "Show the placeholder only while the compose buffer is empty."
  (when (overlayp gm--placeholder-ov)
    (move-overlay gm--placeholder-ov (point-min) (point-min))
    (overlay-put gm--placeholder-ov 'after-string
                 (if (zerop (buffer-size)) gm--placeholder-string ""))))

(defun gm--compose-header ()
  "Header line for the compose buffer."
  (concat " "
          (propertize (format "Reply to %s" (or gm--target-conv-name ""))
                      'face 'gm-header-face)
          "   "
          (propertize "RET send · S-RET newline · C-c C-k cancel"
                      'face 'gm-hint-face)))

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

(define-derived-mode gm-compose-mode text-mode "GM-Compose"
  "Major mode for composing a Google Messages reply."
  (display-line-numbers-mode -1)
  (visual-line-mode 1)
  (setq-local header-line-format '(:eval (gm--compose-header))
              line-prefix " "
              wrap-prefix " ")
  (remove-overlays (point-min) (point-max) 'gm-placeholder t)
  (setq gm--placeholder-ov (make-overlay (point-min) (point-min) nil nil t))
  (overlay-put gm--placeholder-ov 'gm-placeholder t)
  (add-hook 'after-change-functions #'gm--compose-update-placeholder nil t)
  (gm--compose-update-placeholder))

(defun gm--compose-setup ()
  "Per-buffer setup that must run after the major-mode hooks."
  ;; Hide the vi-style ~ markers on empty lines.
  (when (bound-and-true-p vi-tilde-fringe-mode)
    (vi-tilde-fringe-mode -1))
  (when (boundp 'evil-insert-state-local-map)
    (define-key evil-insert-state-local-map (kbd "RET") #'gm-compose-send)
    (define-key evil-insert-state-local-map (kbd "<return>") #'gm-compose-send))
  (when (boundp 'evil-normal-state-local-map)
    (define-key evil-normal-state-local-map (kbd "RET") #'gm-compose-send)
    (define-key evil-normal-state-local-map (kbd "<return>") #'gm-compose-send)))

(add-hook 'gm-compose-mode-hook #'gm--compose-setup)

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
                  (split-window (selected-window) (- gm-compose-height) 'below))))
    (select-window win)
    (switch-to-buffer comp-buf)
    (set-window-dedicated-p win t)
    (gm-compose-mode)
    (setq gm--target-chat-buf chat-buf
          gm--target-conv-id conv-id
          gm--target-conv-name conv-name)
    (when (fboundp 'evil-insert-state)
      (evil-insert-state))
    (goto-char (point-max))))

;;; --- Conversation list (*gm-chats*) ---

(defvar gm--unread-count 0)

(defun gm--chat-row (c width)
  "Render chat-list entry C as one row WIDTH columns wide."
  (let* ((id (gethash "conversation_id" c))
         (name (gm--chat-display-name c))
         (unread (gethash "unread" c))
         (time (gm--relative-time (gethash "last_message_time_ms" c)))
         ;; 7 cols of dot/badge before the name, 2 after the time, 1 gap
         (avail (max 6 (- width 10 (string-width time))))
         (shown (truncate-string-to-width name avail nil nil "…"))
         (row (concat
               " "
               (if unread (propertize "●" 'face 'gm-unread-dot-face) " ")
               " "
               (gm--avatar name t)
               " "
               (if unread (propertize shown 'face 'gm-unread-face) shown)
               (propertize " " 'display
                           `(space :align-to (- right ,(+ 2 (string-width time)))))
               (propertize time 'face (if unread 'gm-unread-dot-face 'gm-timestamp-face))
               " \n")))
    (propertize row 'gm-conv-id id 'gm-conv-name name)))

(defun gm--chats-header (unread)
  "Header line for the sidebar showing UNREAD count."
  (concat " " (propertize "Messages" 'face 'gm-header-face)
          (if (> unread 0)
              (propertize (format "  ● %d" unread) 'face 'gm-unread-dot-face)
            "")))

(defun gm--render-chats (chats)
  "Redraw the sidebar from CHATS, keeping the cursor on the same conversation."
  (let* ((win (get-buffer-window (current-buffer) t))
         (anchor (if win (window-point win) (point)))
         (cur-id (get-text-property anchor 'gm-conv-id))
         (cur-line (line-number-at-pos anchor))
         (width (if win (window-body-width win) gm-sidebar-width))
         (unread 0)
         (inhibit-read-only t))
    (erase-buffer)
    (dolist (c chats)
      (when (gethash "unread" c) (setq unread (1+ unread)))
      (insert (gm--chat-row c width)))
    (setq gm--unread-count unread
          header-line-format (gm--chats-header unread))
    (goto-char (point-min))
    (let ((pos (and cur-id (text-property-any (point-min) (point-max)
                                              'gm-conv-id cur-id))))
      (if pos
          (goto-char pos)
        (forward-line (max 0 (1- cur-line)))))
    (dolist (w (get-buffer-window-list (current-buffer) nil t))
      (set-window-point w (point)))))

(defun gm-chats-refresh ()
  "Fetch and display the conversation list asynchronously."
  (interactive)
  (let ((buf (get-buffer "*gm-chats*")))
    (when buf
      (gm--json-cmd-async
       "chats list --limit 50"
       (lambda (chats)
         (when (buffer-live-p buf)
           (with-current-buffer buf
             (gm--render-chats chats))))))))

(defun gm-open-chat-at-point ()
  "Open the conversation on the current line."
  (interactive)
  (let ((id (get-text-property (point) 'gm-conv-id))
        (name (get-text-property (point) 'gm-conv-name)))
    (unless id (user-error "No conversation at point"))
    (gm-open-chat id name)))

(defun gm-chats-click (event)
  "Open the conversation under the mouse EVENT."
  (interactive "e")
  (mouse-set-point event)
  (gm-open-chat-at-point))

(define-derived-mode gm-chats-mode special-mode "GM-Chats"
  "Major mode for listing Google Messages conversations."
  (display-line-numbers-mode -1)
  (setq-local truncate-lines t
              line-spacing gm-sidebar-line-spacing)
  (hl-line-mode 1))

(define-key gm-chats-mode-map (kbd "RET") #'gm-open-chat-at-point)
(define-key gm-chats-mode-map (kbd "g") #'gm-chats-refresh)
(define-key gm-chats-mode-map (kbd "q") #'quit-window)
(define-key gm-chats-mode-map [mouse-1] #'gm-chats-click)

(defun gm--open-sidebar ()
  "Open or focus the `*gm-chats*' left sidebar."
  (let* ((buf (get-buffer-create "*gm-chats*"))
         (win (display-buffer-in-side-window
               buf
               `((side . left)
                 (slot . 0)
                 (window-width . ,gm-sidebar-width)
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

;;; --- Evil integration ---

(with-eval-after-load 'evil
  (evil-set-initial-state 'gm-chats-mode 'normal)
  (evil-set-initial-state 'gm-chat-mode 'normal)
  (evil-define-key* '(normal motion) gm-chats-mode-map
    (kbd "RET") #'gm-open-chat-at-point
    "gr" #'gm-chats-refresh
    "q" #'quit-window)
  (evil-define-key* '(normal motion) gm-chat-mode-map
    "gr" #'gm-chat-refresh
    "r" #'gm-chat-send
    "i" #'gm-chat-send
    "d" #'gm-insert-media-at-point
    "q" #'quit-window))

;;; --- Push-based DB watcher & desktop notifications ---

(defcustom gm-notify t
  "Whether to show desktop notifications for new messages."
  :type 'boolean)

(defcustom gm-notify-show-preview t
  "Include the sender and message text in notifications.
Turn this off to keep texts (2FA codes, say) off the screen."
  :type 'boolean)

(defcustom gm-notify-preview-length 120
  "Maximum characters of message text shown in a notification."
  :type 'integer)

(defcustom gm-notify-when-viewing nil
  "If non-nil, notify even when the chat is visible in a focused frame."
  :type 'boolean)

(defcustom gm-notify-sound t
  "Whether gm.el plays its own sound for new-message notifications."
  :type 'boolean)

(defcustom gm-notify-sounds '(("Jordy" . "crystal"))
  "Alist of (REGEXP . SOUND) matched, ignoring case, against the chat name.
SOUND is a file path, or a file name without directory or extension that is
looked up in `gm-notify-sound-dirs'."
  :type '(alist :key-type regexp :value-type string))

(defcustom gm-notify-default-sound "Verizon Alert"
  "Sound for chats that match nothing in `gm-notify-sounds'."
  :type '(choice (const nil) string))

(defcustom gm-notify-sound-dirs
  '("~/.local/share/sounds" "~/Sounds" "~/Music" "/usr/share/sounds")
  "Directories searched (recursively) for sounds given by name."
  :type '(repeat directory))

(defvar gm--sound-cache (make-hash-table :test 'equal)
  "Sound spec -> resolved file (or nil).  Restart or clear to re-search.")

(defun gm--sound-key (s)
  (downcase (replace-regexp-in-string "[ _-]+" "" s)))

(defun gm--resolve-sound (spec)
  "Return the audio file for SPEC (path or bare name), or nil."
  (when spec
    (let ((hit (gethash spec gm--sound-cache 'none)))
      (if (not (eq hit 'none))
          hit
        (puthash
         spec
         (let ((f (expand-file-name spec)))
           (if (file-regular-p f)
               f
             (let ((want (gm--sound-key (file-name-base spec))))
               (catch 'found
                 (dolist (dir gm-notify-sound-dirs)
                   (let ((d (expand-file-name dir)))
                     (when (file-directory-p d)
                       (dolist (file (directory-files-recursively
                                      d "\\.\\(wav\\|ogg\\|oga\\|mp3\\|flac\\|opus\\|m4a\\)\\'"))
                         (when (string= want (gm--sound-key (file-name-base file)))
                           (throw 'found file))))))))))
         gm--sound-cache)))))

(defun gm--sound-for (name)
  "Sound spec for the chat called NAME."
  (or (let ((case-fold-search t))
        (cdr (seq-find (lambda (e) (string-match-p (car e) name))
                       gm-notify-sounds)))
      gm-notify-default-sound))

(defun gm--play-sound (file)
  "Play FILE with whichever player is installed, without blocking Emacs."
  (let ((player (seq-find #'executable-find '("pw-play" "paplay" "mpv" "ffplay"))))
    (when (and file player)
      (let ((proc (apply #'start-process "gm-sound" nil player
                         (pcase player
                           ("mpv" (list "--no-video" "--really-quiet" file))
                           ("ffplay" (list "-nodisp" "-autoexit" "-loglevel" "quiet" file))
                           (_ (list file))))))
        (set-process-query-on-exit-flag proc nil)))))

(defvar gm--watch-proc nil)
(defvar gm--watch-debounce nil)
(defvar gm--watch-retry nil)
(defvar gm--watch-start-ms 0
  "Epoch ms when `gm-watch-mode' was enabled; older chats never notify.")
(defvar gm--last-seen (make-hash-table :test 'equal))
(defvar gm--notif-ids (make-hash-table :test 'equal)
  "Conversation id -> last notification id, so new messages replace old ones.")
(defvar gm--watch-initialized nil)

(defun gm--chat-viewed-p (name)
  "Non-nil if NAME's chat buffer is visible in a frame known to be focused."
  (let* ((buf (get-buffer (format "*gm-chat: %s*" name)))
         (win (and buf (get-buffer-window buf t))))
    (and win
         (fboundp 'frame-focus-state)
         (eq (frame-focus-state (window-frame win)) t))))

(defun gm--notify-body (data name)
  "Build a notification body from `chats show' DATA for the chat called NAME."
  (let* ((conv (gethash "conversation" data))
         (pmap (gm--participant-map conv))
         (incoming (seq-remove
                    (lambda (m)
                      (or (gethash "is_from_me" m)
                          (gm--system-noise-p (or (gethash "body" m) ""))))
                    (gethash "messages" data)))
         (m (car (last incoming))))
    (if (not m)
        "New message"
      (let* ((raw (string-trim (or (gethash "body" m) "")))
             (text (if (string-empty-p raw)
                       "Sent an attachment"
                     (replace-regexp-in-string "[ \t\n\r]+" " " raw)))
             (sender (gm--sender-label m pmap))
             (text (if (string= (downcase sender) (downcase name))
                       text
                     (format "%s: %s" sender text))))
        (truncate-string-to-width text gm-notify-preview-length nil nil "…")))))

(defun gm--notify-open (id name)
  "Raise Emacs and open conversation ID called NAME."
  (select-frame-set-input-focus (selected-frame))
  (gm-open-chat id name))

(defun gm--notify-send (id name body)
  "Post a desktop notification for conversation ID with BODY."
  (let ((sound (and gm-notify-sound
                    (gm--resolve-sound (gm--sound-for name)))))
    (when sound (gm--play-sound sound))
    (puthash id
             (notifications-notify
              :suppress-sound (and sound t)
              :title name
              :body (xml-escape-string body)
              :app-name "gmcli"
              :category "im.received"
              :urgency 'normal
              :replaces-id (gethash id gm--notif-ids)
              :actions '("default" "Open")
              :on-action (lambda (_nid _key) (gm--notify-open id name)))
             gm--notif-ids)))

(defun gm--notify (id name)
  "Notify about new messages in conversation ID called NAME."
  (if (not gm-notify-show-preview)
      (gm--notify-send id name "New message")
    (gm--json-cmd-async
     (format "chats show %s --limit 5" (shell-quote-argument id))
     (lambda (data)
       (gm--notify-send id name (gm--notify-body data name))))))

(defun gm--check-updates ()
  "Fetch recent chats asynchronously, notify on new unreads, and refresh open buffers."
  (gm--json-cmd-async
   "chats list --limit 15"
   (lambda (chats)
     (let ((saw-new nil))
       (dolist (c chats)
         (let* ((id (gethash "conversation_id" c))
                (name (gm--chat-display-name c))
                (ts (or (gethash "last_message_time_ms" c) 0))
                (unread (gethash "unread" c))
                (prev (gethash id gm--last-seen)))
           ;; A chat we have not seen before (it just entered the top 15)
           ;; only counts as new if it is newer than when watching began.
           (when (and gm--watch-initialized
                      (> ts (or prev gm--watch-start-ms)))
             (setq saw-new t)
             (let ((chat-buf (get-buffer (format "*gm-chat: %s*" name))))
               (when (buffer-live-p chat-buf)
                 (with-current-buffer chat-buf
                   (gm-chat-refresh))))
             (when (and unread gm-notify
                        (or gm-notify-when-viewing
                            (not (gm--chat-viewed-p name))))
               (gm--notify id name)))
           (puthash id ts gm--last-seen)))
       (when (and saw-new (get-buffer "*gm-chats*"))
         (gm-chats-refresh))
       (setq gm--watch-initialized t)))))

(defun gm--watch-filter (_proc output)
  "Handle inotifywait output from the remote host with a 1-second debounce."
  (when (string-match-p "\\.db" output)
    (when gm--watch-debounce (cancel-timer gm--watch-debounce))
    (setq gm--watch-debounce (run-with-timer 1 nil #'gm--check-updates))))

(defun gm--watch-sentinel (proc _event)
  "Reconnect the watcher after PROC dies while `gm-watch-mode' is on."
  (when (and gm-watch-mode
             (eq proc gm--watch-proc)
             (not (process-live-p proc)))
    (setq gm--watch-proc nil)
    (message "gm: watcher disconnected, retrying in 15s")
    (setq gm--watch-retry
          (run-with-timer
           15 nil
           (lambda ()
             (setq gm--watch-retry nil)
             (when (and gm-watch-mode (not (process-live-p gm--watch-proc)))
               (gm--watch-start)
               (gm--check-updates)))))))

(defun gm--watch-start ()
  "Start the remote inotifywait process."
  (when (process-live-p gm--watch-proc)
    (delete-process gm--watch-proc))
  (setq gm--watch-proc
        (make-process
         :name "gm-watch"
         :buffer nil
         :command (list "ssh" gm-ssh-host
                        "inotifywait -m -q -e modify,close_write --format '%f' ~/.local/state/gmcli")
         :filter #'gm--watch-filter
         :sentinel #'gm--watch-sentinel
         :noquery t)))

;;;###autoload
(define-minor-mode gm-watch-mode
  "Watch the remote gmcli SQLite store over SSH for instant notifications and auto-refresh."
  :global t
  :lighter " GM"
  (if gm-watch-mode
      (progn
        (setq gm--watch-initialized nil
              gm--watch-start-ms (floor (* 1000 (float-time))))
        (clrhash gm--last-seen)
        (gm--check-updates) ; seed initial timestamps
        (gm--watch-start))
    (dolist (timer (list gm--watch-debounce gm--watch-retry))
      (when timer (cancel-timer timer)))
    (setq gm--watch-debounce nil
          gm--watch-retry nil)
    (when (process-live-p gm--watch-proc)
      (delete-process gm--watch-proc))
    (setq gm--watch-proc nil)))

(provide 'gm)
;;; gm.el ends here
