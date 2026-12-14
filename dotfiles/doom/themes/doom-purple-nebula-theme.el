;;; doom-purple-nebula-theme.el --- Inspired by VS Code's Purple Nebula -*- lexical-binding: t; no-byte-compile: t; -*-

(require 'doom-themes)

(defgroup doom-purple-nebula-theme nil
  "Options for the `doom-purple-nebula' theme."
  :group 'doom-themes)

(def-doom-theme doom-purple-nebula
    "A deep cosmic purple theme inspired by Purple Nebula."

  ;; name        default   256       16
  ((bg         '("#181326" "#181326" "black"))
   (bg-alt     '("#120e1d" "#120e1d" "black"))
   (base0      '("#0e0b17" "#0e0b17" "black"))
   (base1      '("#1d172e" "#1d172e" "brightblack"))
   (base2      '("#251e3b" "#251e3b" "brightblack"))
   (base3      '("#31274d" "#31274d" "brightblack"))
   (base4      '("#4a3b73" "#4a3b73" "brightblack"))
   (base5      '("#6c599e" "#6c599e" "brightblack"))
   (base6      '("#9582c4" "#9582c4" "white"))
   (base7      '("#cbbbe8" "#cbbbe8" "white"))
   (base8      '("#f0eaff" "#f0eaff" "brightwhite"))

   (fg         '("#e4dcf5" "#e4dcf5" "brightwhite"))
   (fg-alt     '("#a899c9" "#a899c9" "white"))

   (grey       base5)
   (red        '("#ff5577" "#ff5577" "red"))
   (orange     '("#ff9e64" "#ff9e64" "brightred"))
   (green      '("#50fa7b" "#50fa7b" "green"))
   (teal       '("#36d6c3" "#36d6c3" "brightgreen"))
   (yellow     '("#f7e06c" "#f7e06c" "yellow"))
   (blue       '("#69b4ff" "#69b4ff" "brightblue"))
   (dark-blue  '("#3b2f63" "#3b2f63" "blue"))
   (magenta    '("#e57aff" "#e57aff" "brightmagenta"))
   (violet     '("#a970ff" "#a970ff" "magenta"))
   (cyan       '("#5cecff" "#5cecff" "brightcyan"))
   (dark-cyan  '("#274d63" "#274d63" "cyan"))

   ;; Face categories
   (highlight      violet)
   (vertical-bar   base2)
   (selection      dark-blue)
   (builtin        cyan)
   (comments       base5)
   (doc-comments   (doom-lighten base5 0.15))
   (constants      orange)
   (functions      cyan)
   (keywords       magenta)
   (methods        cyan)
   (operators      magenta)
   (type           yellow)
   (strings        green)
   (variables      fg)
   (numbers        orange)
   (region         `(,(doom-lighten (car bg-alt) 0.14) ,@(cdr base2)))
   (error          red)
   (warning        yellow)
   (success        green)
   (vc-modified    orange)
   (vc-added       green)
   (vc-deleted     red)

   ;; Modeline
   (modeline-fg              fg)
   (modeline-fg-alt          base6)
   (modeline-bg              base1)
   (modeline-bg-inactive     bg-alt)
   (modeline-pad             4))

  ;; Extra face overrides
  (((line-number &override) :foreground base4)
   ((line-number-current-line &override) :foreground magenta :weight 'bold)
   (cursor :background magenta)
   (font-lock-comment-face :foreground comments :slant 'italic)
   (font-lock-keyword-face :foreground keywords :weight 'semi-bold)
   (font-lock-function-name-face :foreground functions)
   (font-lock-type-face :foreground type)
   (font-lock-string-face :foreground strings)
   (hl-line :background base1)
   (mode-line :background modeline-bg :foreground modeline-fg :box `(:line-width ,modeline-pad :color ,modeline-bg))
   (mode-line-inactive :background modeline-bg-inactive :foreground modeline-fg-alt :box `(:line-width ,modeline-pad :color ,modeline-bg-inactive))))

;;; doom-purple-nebula-theme.el ends here
