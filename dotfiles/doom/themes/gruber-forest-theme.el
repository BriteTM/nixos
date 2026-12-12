;;; gruber-forest-theme.el --- Forest cabin & hyprlock theme -*- lexical-binding: t; no-byte-compile: t; -*-

(require 'doom-themes)

(def-doom-theme gruber-forest
    "Deep forest green theme matched to wallpaper and hyprlock."

  ;; Palette (hyprlock + wallpaper)
  ((bg         '("#091d13" nil       nil))         ; hyprlock background
   (bg-alt     '("#06140d" nil       nil))         ; deeper pine shadow
   (base0      '("#05100a" "black"   "black"))
   (base1      '("#0c2418" "#1e1e1e" "brightblack"))
   (base2      '("#112e20" "#2e2e2e" "brightblack"))
   (base3      '("#183b2a" "#262626" "brightblack"))
   (base4      '("#224d38" "#3f3f3f" "brightblack"))
   (base5      '("#32664d" "#525252" "brightblack"))
   (base6      '("#4d7361" "#6b6b6b" "brightblack")) ; muted pine
   (base7      '("#7ea893" "#979797" "brightblack")) ; mist green
   (base8      '("#baebd2" "#dfdfdf" "white"))       ; hyprlock font_color
   (fg         '("#baebd2" "#bfbfbf" "brightwhite")) ; hyprlock font_color
   (fg-alt     '("#7ea893" "#2d2d2d" "white"))

   (grey       base6)
   (red        '("#e06c65" "#ff6655" "red"))         ; soft error red
   (orange     '("#d96b52" "#dd8844" "brightred"))   ; cabin terracotta
   (green      '("#27f58c" "#99bb66" "green"))       ; hyprlock clock
   (emerald    '("#45ae79" "#44b9b1" "green"))       ; hyprlock outer_color
   (moss       '("#8fd460" "#99bb66" "brightgreen")) ; sunlit grass
   (teal       '("#5cd6c8" "#44b9b1" "brightgreen")) ; lake / sky turquoise
   (yellow     '("#d9cdb8" "#ECBE7B" "yellow"))      ; warm shore stones
   (blue       '("#68b5c9" "#51afef" "brightblue"))  ; upper sky blue
   (dark-blue  '("#1b4332" "#2257A0" "blue"))
   (magenta    '("#c98a7c" "#c678dd" "brightmagenta")) ; warm cabin wood
   (violet     '("#8ab8a8" "#a9a1e1" "magenta"))
   (cyan       '("#5cd6c8" "#46D9FF" "brightcyan"))
   (dark-cyan  '("#1c4a3e" "#5699AF" "cyan"))

   ;; Semantic mappings
   (highlight      green)      ; hyprlock clock (#27f58c)
   (vertical-bar   base4)
   (selection      base4)
   (builtin        teal)       ; lake turquoise (#5cd6c8)
   (comments       base6)      ; muted pine (#4d7361)
   (doc-comments   emerald)    ; hyprlock outer_color (#45ae79)
   (constants      orange)     ; cabin terracotta (#d96b52)
   (functions      teal)       ; lake turquoise (#5cd6c8)
   (keywords       emerald)    ; hyprlock outer_color (#45ae79)
   (methods        teal)
   (operators      base7)      ; mist green (#7ea893)
   (type           yellow)     ; warm shore stones (#d9cdb8)
   (strings        moss)       ; sunlit grass (#8fd460)
   (variables      fg)         ; hyprlock font_color (#baebd2)
   (numbers        orange)     ; cabin terracotta (#d96b52)
   (region         base4)
   (error          red)
   (warning        yellow)
   (success        green)
   (vc-modified    yellow)
   (vc-added       emerald)
   (vc-deleted     red))

  ;; Face overrides
  ((cursor             :background red)
   (mode-line          :background base2 :foreground fg)
   (mode-line-inactive :background base1 :foreground base6)
   (corfu-default      :background base2 :foreground fg)
   (corfu-current      :background base4 :foreground "#baebd2")
   (corfu-border       :background emerald)
   (corfu-annotations  :foreground fg-alt)
   (flymake-error      :underline (list :style 'line :color red))
   (flymake-warning    :underline (list :style 'line :color yellow))
   (flymake-note       :underline (list :style 'line :color teal))
   (flymake-popon                 :background base2 :foreground fg)
   (flymake-popon-posframe-border :foreground emerald :background emerald)
   (doom-modeline-evil-normal-state :foreground green :weight 'bold)
   (doom-modeline-evil-insert-state :foreground teal :weight 'bold)
   (doom-modeline-evil-visual-state :foreground orange :weight 'bold)))

;;; gruber-forest-theme.el ends here
