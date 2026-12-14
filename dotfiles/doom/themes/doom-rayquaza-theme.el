;;; doom-rayquaza-theme.el --- Deep ocean teal, emerald, and gold -*- lexical-binding: t; no-byte-compile: t; -*-

(require 'doom-themes)

(defgroup doom-rayquaza-theme nil
  "Options for the `doom-rayquaza' theme."
  :group 'doom-themes)

(def-doom-theme doom-rayquaza
    "A dark theme inspired by the Rayquaza ocean-emerald wallpaper."

  ;; name        default   256       16
  ((bg         '("#061b24" "#061b24" "black"        )) ; Waybar dark pill base
   (bg-alt     '("#04131a" "#04131a" "black"        )) ; Deeper frame/popup bg
   (base0      '("#030e14" "#030e14" "black"        ))
   (base1      '("#061b24" "#061b24" "brightblack"  ))
   (base2      '("#082836" "#082836" "brightblack"  )) ; Current line / subtle panel
   (base3      '("#0a3b50" "#0a3b50" "brightblack"  )) ; Rayquaza body navy-teal
   (base4      '("#12526b" "#12526b" "brightblack"  )) ; Borders / selection
   (base5      '("#3c7487" "#3c7487" "brightblack"  )) ; Comments / line numbers
   (base6      '("#669999" "#669999" "white"        ))
   (base7      '("#9bc7be" "#9bc7be" "white"        )) ; Muted Waybar sage text
   (base8      '("#f0f8f8" "#f0f8f8" "white"        )) ; Rayquaza eye white
   (fg         '("#d8ece6" "#d8ece6" "brightwhite"  ))
   (fg-alt     '("#8ab5ac" "#8ab5ac" "white"        ))

   (grey       base5)
   (red        '("#f07178" "#f07178" "red"          )) ; Errors / deletions
   (orange     '("#e8b05c" "#e8b05c" "brightred"    )) ; Numbers / warnings
   (green      '("#12b87d" "#12b87d" "green"        )) ; Emerald horizon
   (teal       '("#6be6b3" "#6be6b3" "brightgreen"  )) ; Waybar active mint pill
   (yellow     '("#d6e059" "#d6e059" "yellow"       )) ; Rayquaza gold rings
   (blue       '("#3a9ad9" "#3a9ad9" "brightblue"   )) ; Cerulean upper sky
   (dark-blue  '("#004b87" "#004b87" "blue"         )) ; Deep sky top
   (magenta    '("#b48ead" "#b48ead" "magenta"      )) ; Macros / specials
   (violet     '("#8fb4e8" "#8fb4e8" "brightmagenta"))
   (cyan       '("#33c2c2" "#33c2c2" "brightcyan"   )) ; Mid-sky ocean teal
   (dark-cyan  '("#026480" "#026480" "cyan"         )) ; Mid-sky deep teal

   ;; Face categories
   (highlight      teal)
   (vertical-bar   base3)
   (selection      base3)
   (builtin        cyan)
   (comments       base5)
   (doc-comments   (doom-lighten base5 0.18))
   (constants      yellow)
   (functions      teal)
   (keywords       blue)
   (methods        teal)
   (operators      yellow)
   (type           yellow)
   (strings        green)
   (variables      fg)
   (numbers        orange)
   (region         base3)
   (error          red)
   (warning        orange)
   (success        teal)
   (vc-modified    yellow)
   (vc-added       teal)
   (vc-deleted     red)

   ;; Modeline
   (modeline-fg              fg)
   (modeline-fg-alt          base5)
   (modeline-bg              base2)
   (modeline-bg-inactive     bg-alt))

  ;;;; Base theme face overrides
  (((line-number &override) :foreground base4)
   ((line-number-current-line &override) :foreground yellow :weight 'bold)
   ((font-lock-comment-face &override) :slant 'italic)
   (cursor :background yellow)
   (hl-line :background base2)
   (mode-line
    :background modeline-bg :foreground modeline-fg
    :box `(:line-width 2 :color ,base3))
   (mode-line-inactive
    :background modeline-bg-inactive :foreground modeline-fg-alt
    :box `(:line-width 2 :color ,bg-alt))
   (doom-modeline-bar :background teal)
   (doom-modeline-buffer-modified :foreground yellow)
   (evil-ex-lazy-highlight :background dark-cyan :foreground base8)
   (show-paren-match :background base4 :foreground yellow :weight 'bold)
   (vertico-current :background base3 :foreground base8 :weight 'bold)
   (corfu-current :background base3 :foreground base8)
   (which-key-key-face :foreground yellow :weight 'bold)
   (which-key-group-description-face :foreground teal)
   (which-key-command-description-face :foreground fg)))

;;; doom-rayquaza-theme.el ends here
