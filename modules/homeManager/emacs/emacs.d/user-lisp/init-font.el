;;; init-font.el --- init-font.el -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

;; Customize the sample text so that it includes:
;; 1. All uppercase and lowercase English characters.
;; 2. All digits.
;; 3. A few CJK characters.
;; 4. An emoji.
;; 5. A Nerd Font symbol.
(setq list-faces-sample-text "abcdefghijklmnopqrstuvwxyz ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789 你好世界 こんにちは 안녕하세요 😀 ♥ ")
;; Use the default font if it has the glyph.
(setq use-default-font-for-symbols t)

(defconst my/unicode-korean-ranges
  '((#x1100 . #x11FF)     ; Hangul Jamo
    (#x3130 . #x318F)     ; Hangul Compatibility Jamo
    (#xAC00 . #xD7AF))    ; Hangul Syllables
  "A list of Unicode ranges that should be rendered with a Korean font.

This is needed because Hangul in Noto Sans Mono CJK is 0.92 em wide.

See `my/unicode-cjk-ranges'.")

(defconst my/unicode-cjk-ranges
  '((#x02EA . #x02EB)     ; Spacing Modifier Letters (Bopomofo tone marks only)
    ;;(#x1100 . #x11FF)   ; Hangul Jamo
    (#x2E80 . #x2EFF)     ; CJK Radicals Supplement
    (#x2F00 . #x2FDF)     ; Kangxi Radicals
    (#x2FF0 . #x2FFF)     ; Ideographic Description Characters
    (#x3000 . #x303F)     ; CJK Symbols and Punctuation
    (#x3040 . #x309F)     ; Hiragana
    (#x30A0 . #x30FF)     ; Katakana
    (#x3100 . #x312F)     ; Bopomofo
    ;;(#x3130 . #x318F)   ; Hangul Compatibility Jamo
    (#x3190 . #x319F)     ; Kanbun
    (#x31A0 . #x31BF)     ; Bopomofo Extended
    (#x31C0 . #x31EF)     ; CJK Strokes
    (#x31F0 . #x31FF)     ; Katakana Phonetic Extensions
    (#x3200 . #x32FF)     ; Enclosed CJK Letters and Months
    (#x3300 . #x33FF)     ; CJK Compatibility
    (#x3400 . #x4DBF)     ; CJK Unified Ideographs Extension A
    (#x4E00 . #x9FFF)     ; CJK Unified Ideographs
    (#xA960 . #xA97F)     ; Hangul Jamo Extended-A
    ;;(#xAC00 . #xD7AF)   ; Hangul Syllables
    (#xD7B0 . #xD7FF)     ; Hangul Jamo Extended-B
    (#xF900 . #xFAFF)     ; CJK Compatibility Ideographs
    (#xFE10 . #xFE1F)     ; Vertical Forms
    (#xFE30 . #xFE4F)     ; CJK Compatibility Forms
    (#xFE50 . #xFE6F)     ; Small Form Variants
    (#xFF00 . #xFFEF)     ; Halfwidth and Fullwidth Forms
    (#x16FE2 . #x16FE3)   ; Ideographic Symbols and Punctuation (Han only)
    (#x16FF0 . #x16FF6)   ; Ideographic Symbols and Punctuation (Han only)
    (#x1AFF0 . #x1AFFF)   ; Kana Extended-B
    (#x1B000 . #x1B0FF)   ; Kana Supplement
    (#x1B100 . #x1B12F)   ; Kana Extended-A
    (#x1B130 . #x1B16F)   ; Small Kana Extension
    (#x1F200 . #x1F2FF)   ; Enclosed Ideographic Supplement
    (#x20000 . #x2A6DF)   ; CJK Unified Ideographs Extension B
    (#x2A700 . #x2B73F)   ; CJK Unified Ideographs Extension C
    (#x2B740 . #x2B81F)   ; CJK Unified Ideographs Extension D
    (#x2B820 . #x2CEAF)   ; CJK Unified Ideographs Extension E
    (#x2CEB0 . #x2EBEF)   ; CJK Unified Ideographs Extension F
    (#x2EBF0 . #x2EE5F)   ; CJK Unified Ideographs Extension I
    (#x2F800 . #x2FA1F)   ; CJK Compatibility Ideographs Supplement
    (#x30000 . #x3134F)   ; CJK Unified Ideographs Extension G
    (#x31350 . #x323AF)   ; CJK Unified Ideographs Extension H
    (#x323B0 . #x3347F))  ; CJK Unified Ideographs Extension J
  "A list of Unicode ranges that should be rendered with a CJK font.

Each range has a comment.
If the comment does not end with a bracket,
then the range is actually a Unicode block.
If the comment ends with a bracket,
then the range is a sub-range in a Unicode block.

Last updated for Unicode 18.0.0")

;; `fontset-proportional' is for face `variable-pitch'.
(new-fontset "-*-*-*-*-*-*-*-*-*-*-*-*-fontset-proportional" '())
(set-fontset-font "fontset-proportional" '(#x0000 . #x10ffff)     (font-spec :family "Source Serif 4")                 nil 'prepend)
;; Let Noto Serif acts as a fallback for Source Serif 4.
;; Note that the call uses append.
(set-fontset-font "fontset-proportional" '(#x0000 . #x10ffff)     (font-spec :family "Noto Serif")                     nil 'append)
(set-fontset-font "fontset-proportional" 'han                     (font-spec :family "Noto Serif CJK HK")              nil 'prepend)
(set-fontset-font "fontset-proportional" 'kana                    (font-spec :family "Noto Serif CJK HK")              nil 'prepend)
(set-fontset-font "fontset-proportional" 'hangul                  (font-spec :family "Noto Serif CJK HK")              nil 'prepend)
(set-fontset-font "fontset-proportional" 'bopomofo                (font-spec :family "Noto Serif CJK HK")              nil 'prepend)
(set-fontset-font "fontset-proportional" 'kanbun                  (font-spec :family "Noto Serif CJK HK")              nil 'prepend)
(set-fontset-font "fontset-proportional" 'cjk-misc                (font-spec :family "Noto Serif CJK HK")              nil 'prepend)
(set-fontset-font "fontset-proportional" 'ideographic-description (font-spec :family "Noto Serif CJK HK")              nil 'prepend)
(set-fontset-font "fontset-proportional" 'armenian                (font-spec :family "Noto Serif Armenian")            nil 'prepend)
(set-fontset-font "fontset-proportional" 'hebrew                  (font-spec :family "Noto Serif Hebrew")              nil 'prepend)
(set-fontset-font "fontset-proportional" 'devanagari              (font-spec :family "Noto Serif Devanagari")          nil 'prepend)
(set-fontset-font "fontset-proportional" 'bengali                 (font-spec :family "Noto Serif Bengali")             nil 'prepend)
(set-fontset-font "fontset-proportional" 'gurmukhi                (font-spec :family "Noto Serif Gurmukhi")            nil 'prepend)
(set-fontset-font "fontset-proportional" 'gujarati                (font-spec :family "Noto Serif Gujarati")            nil 'prepend)
(set-fontset-font "fontset-proportional" 'oriya                   (font-spec :family "Noto Serif Oriya")               nil 'prepend)
(set-fontset-font "fontset-proportional" 'tamil                   (font-spec :family "Noto Serif Tamil")               nil 'prepend)
(set-fontset-font "fontset-proportional" 'telugu                  (font-spec :family "Noto Serif Telugu")              nil 'prepend)
(set-fontset-font "fontset-proportional" 'kannada                 (font-spec :family "Noto Serif Kannada")             nil 'prepend)
(set-fontset-font "fontset-proportional" 'malayalam               (font-spec :family "Noto Serif Malayalam")           nil 'prepend)
(set-fontset-font "fontset-proportional" 'sinhala                 (font-spec :family "Noto Serif Sinhala")             nil 'prepend)
(set-fontset-font "fontset-proportional" 'thai                    (font-spec :family "Noto Serif Thai")                nil 'prepend)
(set-fontset-font "fontset-proportional" 'lao                     (font-spec :family "Noto Serif Lao")                 nil 'prepend)
(set-fontset-font "fontset-proportional" 'tibetan                 (font-spec :family "Noto Serif Tibetan")             nil 'prepend)
(set-fontset-font "fontset-proportional" 'burmese                 (font-spec :family "Noto Serif Myanmar")             nil 'prepend)
(set-fontset-font "fontset-proportional" 'georgian                (font-spec :family "Noto Serif Georgian")            nil 'prepend)
(set-fontset-font "fontset-proportional" 'ethiopic                (font-spec :family "Noto Serif Ethiopic")            nil 'prepend)
(set-fontset-font "fontset-proportional" 'khmer                   (font-spec :family "Noto Serif Khmer")               nil 'prepend)
(set-fontset-font "fontset-proportional" 'balinese                (font-spec :family "Noto Serif Balinese")            nil 'prepend)
(set-fontset-font "fontset-proportional" 'vithkuqi                (font-spec :family "Noto Serif Vithkuqi")            nil 'prepend)
(set-fontset-font "fontset-proportional" 'todhri                  (font-spec :family "Noto Serif Todhri")              nil 'prepend)
(set-fontset-font "fontset-proportional" 'yezidi                  (font-spec :family "Noto Serif Yezidi")              nil 'prepend)
(set-fontset-font "fontset-proportional" 'old-uyghur              (font-spec :family "Noto Serif Old Uyghur")          nil 'prepend)
(set-fontset-font "fontset-proportional" 'khojki                  (font-spec :family "Noto Serif Khojki")              nil 'prepend)
(set-fontset-font "fontset-proportional" 'grantha                 (font-spec :family "Noto Serif Grantha")             nil 'prepend)
(set-fontset-font "fontset-proportional" 'dogra                   (font-spec :family "Noto Serif Dogra")               nil 'prepend)
(set-fontset-font "fontset-proportional" 'dives-akuru             (font-spec :family "Noto Serif Dives Akuru")         nil 'prepend)
(set-fontset-font "fontset-proportional" 'makasar                 (font-spec :family "Noto Serif Makasar")             nil 'prepend)
(set-fontset-font "fontset-proportional" 'tangut                  (font-spec :family "Noto Serif Tangut")              nil 'prepend)
(set-fontset-font "fontset-proportional" 'khitan-small-script     (font-spec :family "Noto Serif Khitan Small Script") nil 'prepend)
(set-fontset-font "fontset-proportional" 'nyiakeng-puachue-hmong  (font-spec :family "Noto Serif NP Hmong")            nil 'prepend)
(set-fontset-font "fontset-proportional" 'toto                    (font-spec :family "Noto Serif Toto")                nil 'prepend)
(set-fontset-font "fontset-proportional" 'ottoman-siyaq-number    (font-spec :family "Noto Serif Ottoman Siyaq")       nil 'prepend)
;; `ahom' is in `char-script-table' but not in `script-representative-chars'.
(set-fontset-font "fontset-proportional" 'ahom                    (font-spec :family "Noto Serif Ahom")                nil 'prepend)

;; `fontset-serif' is for face `fixed-pitch-serif'.
(new-fontset "-*-*-*-*-*-*-*-*-*-*-*-*-fontset-serif" '())
(set-fontset-font "fontset-serif" '(#x0000 . #x10ffff) (font-spec :family "Go Mono") nil 'prepend)

;; Configure `fontset-default'.
(set-fontset-font "fontset-default" '(#x0000 . #x10ffff)  (font-spec :family "JetBrains Mono NL")              nil 'prepend)
(dolist (range my/unicode-korean-ranges)
  (set-fontset-font "fontset-default" range               (font-spec :family "D2Coding RealMono")              nil 'prepend))
(dolist (range my/unicode-cjk-ranges)
  (set-fontset-font "fontset-default" range               (font-spec :family "Jigmo RealMono")                 nil 'prepend))
(dolist (range my/unicode-cjk-ranges)
  (set-fontset-font "fontset-default" range               (font-spec :family "Jigmo2 RealMono")                nil 'prepend))
(dolist (range my/unicode-cjk-ranges)
  (set-fontset-font "fontset-default" range               (font-spec :family "Jigmo3 RealMono")                nil 'prepend))
(dolist (range my/unicode-cjk-ranges)
  (set-fontset-font "fontset-default" range               (font-spec :family "Noto Sans Mono CJK HK RealMono") nil 'prepend))
(set-fontset-font "fontset-default" 'symbol               (font-spec :family "JuliaMono")                      nil 'prepend)
(set-fontset-font "fontset-default" 'braille              (font-spec :family "JuliaMono")                      nil 'prepend)
(set-fontset-font "fontset-default" 'kaktovik-numeral     (font-spec :family "JuliaMono")                      nil 'prepend)
(set-fontset-font "fontset-default" 'tai-xuan-jing-symbol (font-spec :family "JuliaMono")                      nil 'prepend)
(set-fontset-font "fontset-default" 'counting-rod-numeral (font-spec :family "JuliaMono")                      nil 'prepend)
(set-fontset-font "fontset-default" 'domino-tile          (font-spec :family "JuliaMono")                      nil 'prepend)
(set-fontset-font "fontset-default" 'chess-symbol         (font-spec :family "JuliaMono")                      nil 'prepend)
;; We use explicit range instead of `mahjong-tile' because U+1F004 (紅中) is considered as `emoji' by Emacs.
;; Without the explicit range, Emacs will pick a font for `emoji'.
;; For some reason, when the emoji font is picked, the codepoint sequence U+1F004 U+FE0E (text-style) is always
;; displayed as an emoji even the text-style variant selector is after the codepoint.
;; However, if U+1F004 is classified as a `mahjong-tile' in the first place,
;; The codepoint sequence U+1F004 U+FE0F (emoji-style) will be displayed as an emoji.
(set-fontset-font "fontset-default" '(#x1F000 . #x1F02F)  (font-spec :family "GL-MahjongTile-Clr FullWidth")   nil 'prepend)
;; U+E000..U+F8FF is Private Use Area in Basic Multilingual Plane.
(set-fontset-font "fontset-default" '(#xE000 . #xF8FF)    (font-spec :family "Symbols Nerd Font Mono")         nil 'prepend)
;; U+F0000..U+FFFFD is Supplementary Private Use Area-A
(set-fontset-font "fontset-default" '(#xF0000 . #xFFFFD)  (font-spec :family "Symbols Nerd Font Mono")         nil 'prepend)

(setq face-font-rescale-alist
      '(("-cdac$" . 1.3)
        ("Apple Color Emoji" . 0.94117647)))

;; Assign the faces to their fontsets.
;; `emacs -nw` will fail if `set-face-attribute' is called with
;; :font or :fontset.
;; So we only run the assignments in GUI.
(when (display-graphic-p)
  (set-face-attribute
   'default
   nil
   :font "fontset-default"
   ;; :fontset is an undocumented feature.
   :fontset "fontset-default"
   :height 130
   ;; Emacs does not support per-font normal and bold weight selection.
   ;; So we pick use the weight of the latin font as the main weight.
   :weight 'light)
  (set-face-attribute
   'variable-pitch
   nil
   :font "fontset-proportional"
   ;; :fontset is an undocumented feature.
   :fontset "fontset-proportional"
   :height 160
   :weight 'regular)
  ;; Make face `fixed-pitch' inherit face `default'.
  ;; Themes like Modus expect `fixed-pitch' to be configured by the user.
  (set-face-attribute
   'fixed-pitch
   nil
   :family 'unspecified
   :inherit 'default)
  (set-face-attribute
   'fixed-pitch-serif
   nil
   :font "fontset-serif"
   ;; :fontset is an undocumented feature.
   :fontset "fontset-serif"
   :width 'unspecified
   :height 'unspecified
   :weight 'unspecified
   :slant 'unspecified))

(provide 'init-font)
;;; init-font.el ends here
