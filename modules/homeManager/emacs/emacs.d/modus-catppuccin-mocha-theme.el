;;; modus-catppuccin-mocha-theme.el --- Catppuccin Mocha built on the Modus themes -*- lexical-binding: t; -*-

;;; Commentary:
;;
;; Catppuccin Mocha as a Modus derivative theme, per the Info node
;; `(modus-themes) Build on top of the Modus themes'.
;;
;; Every entry of a Modus palette is set explicitly.  Colors come from the
;; Catppuccin palette v1.8.0.  Each choice names its source, in order of
;; precedence: the Catppuccin style guide, catppuccin/nvim (canonical port),
;; catppuccin-theme (the Emacs port, for Emacs-only faces), then bat.
;; "no Catppuccin source" marks a choice none of them covers.
;;
;; Opacities from the style guide are blends over base, computed as
;; catppuccin/nvim's `blend': alpha * color + (1 - alpha) * base.
;;
;; `modus-themes-generate-palette' only assembles and validates the palette:
;; with every entry given, it derives nothing.  Its derived values (the
;; -warmer, -cooler, -faint, -intense foregrounds) were computed once with a
;; graphical color model and written out, because in a terminal frame Emacs
;; approximates colors and the derivation would be wrong.

;;; Code:

;; modus-themes.el ships in etc/themes/, which is on `custom-theme-load-path'
;; but not on `load-path', so load it like the built-in Modus themes do.
(require-theme 'modus-themes)

(defconst modus-catppuccin-mocha-colors
  '(
    (rosewater "#f5e0dc")
    (flamingo  "#f2cdcd")
    (mauve     "#cba6f7")
    (peach     "#fab387")
    (teal      "#94e2d5")
    (sky       "#89dceb")
    (sapphire  "#74c7ec")
    (lavender  "#b4befe")
    (text      "#cdd6f4")
    (subtext1  "#bac2de")
    (subtext0  "#a6adc8")
    (overlay2  "#9399b2")
    (overlay1  "#7f849c")
    (overlay0  "#6c7086")
    (surface2  "#585b70")
    (surface1  "#45475a")
    (surface0  "#313244")
    (base      "#1e1e2e")
    (mantle    "#181825")
    (crust     "#11111b")
    ;; pink, red, maroon, yellow, green, blue: same names as Modus colors, defined in
    ;; `modus-catppuccin-mocha-named-colors' with the Catppuccin values
    )
  "Catppuccin Mocha palette v1.8.0, as named colors.")

(defconst modus-catppuccin-mocha-named-colors
  '(
    ;; Basic values

    (bg-main     "#1e1e2e") ; base, style guide: Background Pane
    (bg-dim      "#181825") ; mantle, style guide: Secondary Panes
    (fg-main     "#cdd6f4") ; text, style guide: Body Copy
    (fg-dim      "#7f849c") ; overlay1, style guide: Subtle
    (fg-alt      "#bac2de") ; subtext1, style guide: Sub-Headlines, Labels
    (bg-active   "#45475a") ; surface1, style guide: Surface Elements
    (bg-inactive "#313244") ; surface0, style guide: Surface Elements
    (border      "#6c7086") ; overlay0, style guide: Terminals, Inactive Border

    ;; Common accent foregrounds

    (red             "#f38ba8") ; red
    (red-warmer      "#f797ac") ; derived by modus-themes-generate-palette
    (red-cooler      "#e397c1") ; derived by modus-themes-generate-palette
    (red-faint       "#f597b1") ; derived by modus-themes-generate-palette
    (red-intense     "#f27a9b") ; derived by modus-themes-generate-palette
    (green           "#a6e3a1") ; green
    (green-warmer    "#8cb761") ; derived by modus-themes-generate-palette
    (green-cooler    "#65b785") ; derived by modus-themes-generate-palette
    (green-faint     "#8ada83") ; derived by modus-themes-generate-palette
    (green-intense   "#abe5a6") ; derived by modus-themes-generate-palette
    (yellow          "#f9e2af") ; yellow
    (yellow-warmer   "#f6a350") ; derived by modus-themes-generate-palette
    (yellow-cooler   "#c8a47e") ; derived by modus-themes-generate-palette
    (yellow-faint    "#f7d488") ; derived by modus-themes-generate-palette
    (yellow-intense  "#fae4b3") ; derived by modus-themes-generate-palette
    (blue            "#89b4fa") ; blue
    (blue-warmer     "#aab5e7") ; derived by modus-themes-generate-palette
    (blue-cooler     "#95b5fc") ; derived by modus-themes-generate-palette
    (blue-faint      "#95bcfb") ; derived by modus-themes-generate-palette
    (blue-intense    "#76a8fa") ; derived by modus-themes-generate-palette
    (magenta         "#cba6f7") ; mauve, tinted8 scheme magenta
    (magenta-warmer  "#dbaae6") ; derived by modus-themes-generate-palette
    (magenta-cooler  "#c6aafa") ; derived by modus-themes-generate-palette
    (magenta-faint   "#d1aff8") ; derived by modus-themes-generate-palette
    (magenta-intense "#c093f6") ; derived by modus-themes-generate-palette
    (cyan            "#89dceb") ; sky, tinted8 scheme cyan
    (cyan-warmer     "#62abbf") ; derived by modus-themes-generate-palette
    (cyan-cooler     "#3babe5") ; derived by modus-themes-generate-palette
    (cyan-faint      "#69d3e6") ; derived by modus-themes-generate-palette
    (cyan-intense    "#8fdeec") ; derived by modus-themes-generate-palette

    ;; Uncommon accent foregrounds (no face uses these directly, only mappings)

    (rust   "#fab387") ; peach, nearest Catppuccin accent
    (gold   "#f9e2af") ; yellow, nearest Catppuccin accent
    (olive  "#a6e3a1") ; green, nearest Catppuccin accent
    (slate  "#74c7ec") ; sapphire, nearest Catppuccin accent
    (indigo "#b4befe") ; lavender, nearest Catppuccin accent
    (maroon "#eba0ac") ; maroon, same name in Catppuccin
    (pink   "#f5c2e7") ; pink, same name in Catppuccin

    ;; Common accent backgrounds (Catppuccin opacity blends over base: 30%, 20%, 10%;
    ;; generate-palette lightens pastels to near-white here)

    (bg-red-intense     "#5e3f53") ; red at 30% over base
    (bg-green-intense   "#475951") ; green at 30% over base
    (bg-yellow-intense  "#605955") ; yellow at 30% over base
    (bg-blue-intense    "#3e4b6b") ; blue at 30% over base
    (bg-magenta-intense "#52476a") ; mauve at 30% over base
    (bg-cyan-intense    "#3e5767") ; sky at 30% over base
    (bg-red-subtle      "#493446") ; red at 20% over base
    (bg-green-subtle    "#394545") ; green at 20% over base
    (bg-yellow-subtle   "#4a4548") ; yellow at 20% over base
    (bg-blue-subtle     "#333c57") ; blue at 20% over base
    (bg-magenta-subtle  "#413956") ; mauve at 20% over base
    (bg-cyan-subtle     "#334454") ; sky at 20% over base
    (bg-red-nuanced     "#33293a") ; red at 10% over base
    (bg-green-nuanced   "#2c323a") ; green at 10% over base
    (bg-yellow-nuanced  "#34323b") ; yellow at 10% over base
    (bg-blue-nuanced    "#292d42") ; blue at 10% over base
    (bg-magenta-nuanced "#2f2c42") ; mauve at 10% over base
    (bg-cyan-nuanced    "#293141") ; sky at 10% over base

    ;; Uncommon accent background and foreground pairs

    (bg-clay     "#48414e") ; flamingo at 20% over base
    (fg-clay     "#f2cdcd") ; flamingo
    (bg-ochre    "#4a3c40") ; peach at 20% over base
    (fg-ochre    "#fab387") ; peach
    (bg-lavender "#3c3e58") ; lavender at 20% over base
    (fg-lavender "#b4befe") ; lavender
    (bg-sage     "#36454f") ; teal at 20% over base
    (fg-sage     "#94e2d5") ; teal

    ;; Graphs

    (bg-graph-red-0     "#f38ba8") ; red
    (bg-graph-red-1     "#f54c7b") ; tinted8 scheme red-dim
    (bg-graph-green-0   "#a6e3a1") ; green
    (bg-graph-green-1   "#75da6d") ; tinted8 scheme green-dim
    (bg-graph-yellow-0  "#f9e2af") ; yellow
    (bg-graph-yellow-1  "#fbd070") ; tinted8 scheme yellow-dim
    (bg-graph-blue-0    "#89b4fa") ; blue
    (bg-graph-blue-1    "#478dff") ; tinted8 scheme blue-dim
    (bg-graph-magenta-0 "#cba6f7") ; mauve
    (bg-graph-magenta-1 "#aa67f9") ; tinted8 scheme magenta-dim
    (bg-graph-cyan-0    "#89dceb") ; sky
    (bg-graph-cyan-1    "#74c7ec") ; tinted8 scheme cyan-dim

    ;; Special purpose

    (bg-completion             "#313244") ; surface0, catppuccin/nvim PmenuSel
    (bg-hover                  "#45475a") ; surface1, catppuccin/nvim LspReferenceText, illuminatedWord
    (bg-hover-secondary        "#585b70") ; surface2, style guide: Surface Elements
    (bg-hl-line                "#303042") ; style guide: Cursor Line, text at 10% over base
    (bg-region                 "#3b3d4f") ; style guide: Selection Background, overlay2 at 25% over base
    (bg-mode-line-active       "#181825") ; mantle, catppuccin/nvim StatusLine
    (fg-mode-line-active       "#cdd6f4") ; text, catppuccin/nvim StatusLine
    (border-mode-line-active   "#181825") ; mantle, catppuccin/nvim StatusLine has no border
    (bg-mode-line-inactive     "#181825") ; mantle, catppuccin/nvim StatusLineNC
    (fg-mode-line-inactive     "#45475a") ; surface1, catppuccin/nvim StatusLineNC
    (border-mode-line-inactive "#181825") ; mantle, catppuccin/nvim StatusLineNC has no border
    (modeline-err              "#f38ba8") ; red, style guide: Errors
    (modeline-warning          "#f9e2af") ; yellow, style guide: Warnings
    (modeline-info             "#94e2d5") ; teal, style guide: Information
    (bg-tab-bar                "#181825") ; mantle, catppuccin/nvim TabLineFill
    (bg-tab-current            "#1e1e2e") ; base, catppuccin/nvim TabLineSel -> Normal
    (bg-tab-other              "#11111b") ; crust, catppuccin/nvim TabLine

    ;; Diffs

    (bg-added           "#394545") ; style guide: Diff & Merge, Inserted Line BG, green at 20% (15-25%)
    (bg-added-faint     "#2c323a") ; style guide: Diff & Merge, Inserted Text BG lower bound, green at 10%
    (bg-added-refine    "#475951") ; green at 30%, catppuccin/nvim DiffText; stronger than the line so refined words stand out
    (bg-added-fringe    "#a6e3a1") ; green, catppuccin/nvim GitSigns
    (fg-added           "#a6e3a1") ; green, style guide: Diff & Merge
    (fg-added-intense   "#89d88b") ; palette v1.8.0 ANSI bright green
    (bg-changed         "#333c57") ; style guide: Diff & Merge, Changed Line BG, blue at 20% (15-25%)
    (bg-changed-faint   "#292d42") ; style guide: Diff & Merge, Changed Text BG lower bound, blue at 10%
    (bg-changed-refine  "#3e4b6b") ; blue at 30%, catppuccin/nvim DiffText; stronger than the line so refined words stand out
    (bg-changed-fringe  "#89b4fa") ; blue, catppuccin/nvim GitSigns
    (fg-changed         "#89b4fa") ; blue, style guide: Diff & Merge
    (fg-changed-intense "#74a8fc") ; palette v1.8.0 ANSI bright blue
    (bg-removed         "#493446") ; style guide: Diff & Merge, Removed Line BG, red at 20% (15-25%)
    (bg-removed-faint   "#33293a") ; style guide: Diff & Merge, Removed Text BG lower bound, red at 10%
    (bg-removed-refine  "#5e3f53") ; red at 30%, catppuccin/nvim DiffText; stronger than the line so refined words stand out
    (bg-removed-fringe  "#f38ba8") ; red, catppuccin/nvim GitSigns
    (fg-removed         "#f38ba8") ; red, style guide: Diff & Merge
    (fg-removed-intense "#f37799") ; palette v1.8.0 ANSI bright red
    (bg-diff-context    "#181825") ; mantle, style guide: Secondary Panes

    ;; Paren match

    (bg-paren-match      "#393b4d") ; catppuccin/nvim MatchParen: darken(surface1, 0.70, base)
    (bg-paren-expression "#313244") ; surface0, as show-paren-match-expression in init-theme.el

    ;; Terminal colors (palette v1.8.0 ansiColors; Modus defines these in its common mappings)

    (bg-term-black          "#45475a") ; surface1, ANSI black
    (fg-term-black          "#45475a") ; surface1, ANSI black
    (bg-term-black-bright   "#585b70") ; surface2, ANSI bright black
    (fg-term-black-bright   "#585b70") ; surface2, ANSI bright black
    (bg-term-red-bright     "#f37799") ; ANSI bright red
    (fg-term-red-bright     "#f37799") ; ANSI bright red
    (bg-term-green-bright   "#89d88b") ; ANSI bright green
    (fg-term-green-bright   "#89d88b") ; ANSI bright green
    (bg-term-yellow-bright  "#ebd391") ; ANSI bright yellow
    (fg-term-yellow-bright  "#ebd391") ; ANSI bright yellow
    (bg-term-blue-bright    "#74a8fc") ; ANSI bright blue
    (fg-term-blue-bright    "#74a8fc") ; ANSI bright blue
    (bg-term-magenta-bright "#f2aede") ; ANSI bright magenta
    (fg-term-magenta-bright "#f2aede") ; ANSI bright magenta
    (bg-term-cyan-bright    "#6bd7ca") ; ANSI bright cyan
    (fg-term-cyan-bright    "#6bd7ca") ; ANSI bright cyan
    (bg-term-white          "#a6adc8") ; subtext0, ANSI white
    (fg-term-white          "#a6adc8") ; subtext0, ANSI white
    (bg-term-white-bright   "#bac2de") ; subtext1, ANSI bright white
    (fg-term-white-bright   "#bac2de") ; subtext1, ANSI bright white

    ;; Search backgrounds (catppuccin/nvim blends)

    (bg-search-lazy-nvim    "#3e5767") ; catppuccin/nvim Search: darken(sky, 0.30, base)
    (bg-search-replace-nvim "#7ec9d8") ; catppuccin/nvim IncSearch: darken(sky, 0.90, base)
    )
  "Named colors of every Modus palette entry, for Catppuccin Mocha.")

(defconst modus-catppuccin-mocha-mappings
  '(
    ;; Region

    (fg-region unspecified) ; catppuccin/nvim Visual sets no foreground, so syntax colors show through the region

    ;; General mappings

    (cursor               rosewater) ; style guide: Cursor
    (keybind              blue) ; catppuccin-theme (Emacs) help-key-binding
    (name                 blue) ; catppuccin-theme (Emacs) gnus-header-name
    (identifier           subtext0) ; catppuccin-theme (Emacs) magit-hash
    (err                  red) ; style guide: Errors
    (warning              yellow) ; style guide: Warnings
    (info                 teal) ; style guide: Information
    (underline-err        red) ; style guide: Errors
    (underline-warning    yellow) ; style guide: Warnings
    (underline-note       teal) ; style guide: Information
    (bg-prominent-err     red) ; catppuccin/nvim @comment.error
    (fg-prominent-err     base) ; catppuccin/nvim @comment.error
    (bg-prominent-warning yellow) ; catppuccin/nvim @comment.warning
    (fg-prominent-warning base) ; catppuccin/nvim @comment.warning
    (bg-prominent-note    rosewater) ; catppuccin/nvim @comment.note
    (fg-prominent-note    base) ; catppuccin/nvim @comment.note
    (bg-active-argument   surface0) ; catppuccin/nvim LspSignatureActiveParameter
    (fg-active-argument   text) ; catppuccin/nvim LspSignatureActiveParameter sets no foreground, so Normal
    (bg-active-value      surface0) ; no Catppuccin source; like bg-active-argument
    (fg-active-value      green) ; catppuccin-theme (Emacs) transient-value -> font-lock-string-face

    ;; Code mappings

    (builtin      red) ; style guide: Builtins
    (comment      overlay2) ; style guide: Comments
    (constant     peach) ; style guide: Constants, Numbers
    (docstring    teal) ; catppuccin/nvim @string.documentation
    (docmarkup    mauve) ; bat: entity.name.tag.documentation
    (fnname       blue) ; style guide: Methods, Functions
    (fnname-call  blue) ; style guide: Methods, Functions
    (keyword      mauve) ; style guide: Keyword
    (preprocessor pink) ; catppuccin/nvim PreProc
    (property     blue) ; style guide: Property
    (rx-backslash pink) ; style guide: Escape Sequences, Regex
    (rx-construct pink) ; style guide: Escape Sequences, Regex
    (string       green) ; style guide: Strings
    (type         yellow) ; style guide: Types
    (variable     text) ; catppuccin/nvim @variable
    (variable-use text) ; catppuccin/nvim @variable
    (bracket      overlay2) ; style guide: Braces, Delimiters
    (delimiter    overlay2) ; style guide: Braces, Delimiters
    (number       peach) ; style guide: Constants, Numbers
    (operator     sky) ; style guide: Operators
    (punctuation  overlay2) ; style guide: Braces, Delimiters

    ;; Accent mappings

    (accent-0 blue) ; catppuccin-theme (Emacs) dired-directory, orderless-match-face-0
    (accent-1 mauve) ; catppuccin-theme (Emacs) orderless-match-face-1
    (accent-2 teal) ; catppuccin-theme (Emacs) orderless-match-face-2
    (accent-3 peach) ; catppuccin-theme (Emacs) orderless-match-face-3

    ;; Button mappings

    (fg-button-active   text) ; style guide: Body Copy
    (fg-button-inactive overlay1) ; style guide: Subtle
    (bg-button-active   surface1) ; style guide: Surface Elements
    (bg-button-inactive surface0) ; style guide: Surface Elements

    ;; Completion mappings

    (fg-completion-match-0 blue) ; catppuccin-theme (Emacs) orderless-match-face-0
    (fg-completion-match-1 mauve) ; catppuccin-theme (Emacs) orderless-match-face-1
    (fg-completion-match-2 teal) ; catppuccin-theme (Emacs) orderless-match-face-2
    (fg-completion-match-3 peach) ; catppuccin-theme (Emacs) orderless-match-face-3
    (bg-completion-match-0 unspecified) ; catppuccin-theme (Emacs) orderless sets no background
    (bg-completion-match-1 unspecified) ; catppuccin-theme (Emacs) orderless sets no background
    (bg-completion-match-2 unspecified) ; catppuccin-theme (Emacs) orderless sets no background
    (bg-completion-match-3 unspecified) ; catppuccin-theme (Emacs) orderless sets no background

    ;; Date mappings

    (date-common           subtext0) ; catppuccin-theme (Emacs) org-date -> org-agenda-date
    (date-deadline         yellow) ; catppuccin-theme (Emacs) org-imminent-deadline -> org-warning
    (date-deadline-subtle  maroon) ; catppuccin-theme (Emacs) org-upcoming-deadline
    (date-event            text) ; catppuccin-theme (Emacs) org-agenda-calendar-event -> default
    (date-holiday          mauve) ; catppuccin-theme (Emacs) diary-anniversary -> font-lock-keyword-face
    (date-holiday-other    blue) ; no Catppuccin source; blue, as Modus
    (date-now              text) ; style guide: Body Copy
    (date-range            text) ; catppuccin-theme (Emacs) org-agenda-calendar-daterange -> default
    (date-scheduled        green) ; catppuccin-theme (Emacs) org-scheduled
    (date-scheduled-subtle green) ; catppuccin-theme (Emacs) org-scheduled (Modus applies this mapping to org-scheduled)
    (date-weekday          yellow)   ; distinct from the red weekend and the blue month header; the user's choice
    (date-weekend          red)      ; weekend in red, as on printed calendars (red-letter days)

    ;; Line number mappings

    (fg-line-number-inactive overlay1) ; style guide: Line Numbers
    (fg-line-number-active   lavender) ; style guide: Active Line Number
    (bg-line-number-inactive base) ; catppuccin/nvim LineNr has no background, so Normal
    (bg-line-number-active   base) ; catppuccin/nvim CursorLineNr has no background, so Normal
    (fringe                  base) ; catppuccin-theme (Emacs) fringe; catppuccin/nvim SignColumn has no background

    ;; Link mappings

    (fg-link                 blue) ; style guide: Normal Links
    (underline-link          blue) ; style guide: Normal Links
    (fg-link-symbolic        pink) ; catppuccin-theme (Emacs) dired-symlink
    (underline-link-symbolic pink) ; catppuccin-theme (Emacs) dired-symlink
    (fg-link-visited         lavender) ; style guide: Followed Links
    (underline-link-visited  lavender) ; style guide: Followed Links
    (bg-link                 unspecified) ; catppuccin/nvim links set no background
    (bg-link-symbolic        unspecified) ; catppuccin/nvim links set no background
    (bg-link-visited         unspecified) ; catppuccin/nvim links set no background

    ;; Mail mappings

    (mail-cite-0    green) ; catppuccin-theme (Emacs) message-cited-text-1, mu4e-cited-1-face
    (mail-cite-1    overlay2) ; catppuccin-theme (Emacs) message-cited-text-2 -> font-lock-comment-face
    (mail-cite-2    overlay2) ; catppuccin-theme (Emacs) message-cited-text-3 -> font-lock-comment-face
    (mail-cite-3    overlay2) ; catppuccin-theme (Emacs) message-cited-text-4 -> font-lock-comment-face
    (mail-part      green) ; catppuccin-theme (Emacs) message-mml
    (mail-recipient text) ; catppuccin-theme (Emacs) message-header-to
    (mail-subject   blue) ; catppuccin-theme (Emacs) message-header-subject
    (mail-other     mauve) ; catppuccin-theme (Emacs) message-header-other

    ;; Mark mappings

    (bg-mark-delete bg-red-subtle) ; no Catppuccin source; red at 20%, as Modus pairs it with the delete mark
    (fg-mark-delete maroon) ; catppuccin-theme (Emacs) dired-flagged
    (bg-mark-select bg-cyan-subtle) ; no Catppuccin source; sky at 20%, as Modus
    (fg-mark-select yellow) ; catppuccin-theme (Emacs) ibuffer-marked, kmacro-menu-marked -> warning
    (bg-mark-other  bg-yellow-subtle) ; no Catppuccin source; yellow at 20%, as Modus
    ;; typos:ignore-next-line: proced is the Emacs package, not a misspelling
    (fg-mark-other  red) ; catppuccin-theme (Emacs) proced-marked -> error; treemacs-marked-file-face

    ;; Paren match mappings

    (fg-paren-match        peach) ; catppuccin/nvim MatchParen
    (underline-paren-match unspecified) ; catppuccin/nvim MatchParen has no underline

    ;; Prompt mappings

    (fg-prompt subtext0) ; catppuccin-theme (Emacs) minibuffer-prompt
    (bg-prompt unspecified) ; catppuccin-theme (Emacs) minibuffer-prompt sets no background

    ;; Prose mappings

    (fg-prose-code            green) ; catppuccin-theme (Emacs) org-code; catppuccin/nvim @markup.raw
    (fg-prose-macro           mauve) ; no Catppuccin source; mauve, style guide Keyword
    (fg-prose-verbatim        green) ; catppuccin/nvim @markup.raw
    (prose-done               overlay2) ; catppuccin-theme (Emacs) org-done -> font-lock-comment-face
    (prose-todo               peach) ; catppuccin-theme (Emacs) org-todo
    (prose-metadata           overlay2) ; catppuccin-theme (Emacs) org-meta-line -> font-lock-comment-face
    (prose-metadata-value     sapphire) ; catppuccin-theme (Emacs) org-document-info (org-property-value has no color of its own)
    (prose-table              overlay0) ; catppuccin-theme (Emacs) org-table
    (prose-table-formula      pink) ; catppuccin-theme (Emacs) org-formula
    (prose-tag                mauve) ; catppuccin-theme (Emacs) org-tag
    (bg-prose-block-delimiter mantle) ; catppuccin-theme (Emacs) org-block-begin-line, org-block
    (fg-prose-block-delimiter overlay2) ; catppuccin-theme (Emacs) org-block-begin-line -> org-meta-line
    (bg-prose-block-contents  mantle) ; catppuccin-theme (Emacs) org-block
    (bg-prose-code            unspecified) ; catppuccin-theme (Emacs) org-code sets no background
    (bg-prose-macro           unspecified) ; no Catppuccin source; no background, as Modus
    (bg-prose-verbatim        unspecified) ; no Catppuccin source; no background, as Modus

    ;; Rainbow mappings (rainbow-0 is depth 1)

    (rainbow-0 red) ; style guide: Rainbow Highlights #1
    (rainbow-1 peach) ; style guide: Rainbow Highlights #2
    (rainbow-2 yellow) ; style guide: Rainbow Highlights #3
    (rainbow-3 green) ; style guide: Rainbow Highlights #4
    (rainbow-4 sapphire) ; style guide: Rainbow Highlights #5
    (rainbow-5 lavender) ; style guide: Rainbow Highlights #6
    (rainbow-6 mauve) ; catppuccin-theme (Emacs) rainbow-delimiters-depth-7-face
    (rainbow-7 maroon) ; catppuccin-theme (Emacs) rainbow-delimiters-depth-8-face
    (rainbow-8 red) ; no Catppuccin source; the style guide rainbow starts over at red

    ;; Search mappings (search follows catppuccin/nvim for readable text)

    (bg-search-current    red) ; style guide: Active Search BG; catppuccin/nvim CurSearch
    (fg-search-current    mantle) ; catppuccin/nvim CurSearch
    (bg-search-lazy       bg-search-lazy-nvim) ; catppuccin/nvim Search: darken(sky, 0.30, base)
    (fg-search-lazy       text) ; catppuccin/nvim Search
    (bg-search-static     red) ; catppuccin-theme (Emacs) match
    (fg-search-static     mantle) ; catppuccin-theme (Emacs) match
    (bg-search-replace    bg-search-replace-nvim) ; catppuccin/nvim IncSearch (also used for :s///c): darken(sky, 0.90, base)
    (fg-search-replace    mantle) ; catppuccin/nvim IncSearch
    (bg-search-rx-group-0 bg-blue-subtle) ; no Catppuccin source; blue at 20%, as Modus
    (bg-search-rx-group-1 bg-green-subtle) ; no Catppuccin source; green at 20%, as Modus
    (bg-search-rx-group-2 bg-red-subtle) ; no Catppuccin source; red at 20%, as Modus
    (bg-search-rx-group-3 bg-magenta-subtle) ; no Catppuccin source; mauve at 20%, as Modus
    (fg-search-rx-group-0 text) ; style guide: Body Copy
    (fg-search-rx-group-1 text) ; style guide: Body Copy
    (fg-search-rx-group-2 text) ; style guide: Body Copy
    (fg-search-rx-group-3 text) ; style guide: Body Copy

    ;; Space mappings

    (bg-space     unspecified) ; catppuccin/nvim Whitespace sets no background
    (fg-space     surface1) ; catppuccin/nvim Whitespace
    (bg-space-err bg-red-intense) ; no Catppuccin source; red at 30%, as Modus

    ;; Terminal mappings (palette v1.8.0 ansiColors)

    (bg-term-red     red) ; ANSI red
    (fg-term-red     red) ; ANSI red
    (bg-term-green   green) ; ANSI green
    (fg-term-green   green) ; ANSI green
    (bg-term-yellow  yellow) ; ANSI yellow
    (fg-term-yellow  yellow) ; ANSI yellow
    (bg-term-blue    blue) ; ANSI blue
    (fg-term-blue    blue) ; ANSI blue
    (bg-term-magenta pink) ; ANSI magenta is pink
    (fg-term-magenta pink) ; ANSI magenta is pink
    (bg-term-cyan    teal) ; ANSI cyan is teal
    (fg-term-cyan    teal) ; ANSI cyan is teal

    ;; Heading mappings

    (fg-heading-0       blue) ; catppuccin-theme (Emacs) org-document-title
    (fg-heading-1       red) ; style guide: Rainbow Highlights #1
    (fg-heading-2       peach) ; style guide: Rainbow Highlights #2
    (fg-heading-3       yellow) ; style guide: Rainbow Highlights #3
    (fg-heading-4       green) ; style guide: Rainbow Highlights #4
    (fg-heading-5       sapphire) ; style guide: Rainbow Highlights #5
    (fg-heading-6       lavender) ; style guide: Rainbow Highlights #6
    (fg-heading-7       mauve) ; catppuccin-theme (Emacs) org-level-7
    (fg-heading-8       maroon) ; catppuccin-theme (Emacs) org-level-8
    (bg-heading-0       unspecified) ; style guide: headings have no background
    (bg-heading-1       unspecified) ; style guide: headings have no background
    (bg-heading-2       unspecified) ; style guide: headings have no background
    (bg-heading-3       unspecified) ; style guide: headings have no background
    (bg-heading-4       unspecified) ; style guide: headings have no background
    (bg-heading-5       unspecified) ; style guide: headings have no background
    (bg-heading-6       unspecified) ; style guide: headings have no background
    (bg-heading-7       unspecified) ; style guide: headings have no background
    (bg-heading-8       unspecified) ; style guide: headings have no background
    (overline-heading-0 unspecified) ; style guide: headings have no overline
    (overline-heading-1 unspecified) ; style guide: headings have no overline
    (overline-heading-2 unspecified) ; style guide: headings have no overline
    (overline-heading-3 unspecified) ; style guide: headings have no overline
    (overline-heading-4 unspecified) ; style guide: headings have no overline
    (overline-heading-5 unspecified) ; style guide: headings have no overline
    (overline-heading-6 unspecified) ; style guide: headings have no overline
    (overline-heading-7 unspecified) ; style guide: headings have no overline
    (overline-heading-8 unspecified) ; style guide: headings have no overline
    )
  "Semantic mappings of every Modus palette entry, for Catppuccin Mocha.")

(defvar modus-catppuccin-mocha-palette
  (modus-themes-generate-palette
   (append modus-catppuccin-mocha-named-colors modus-catppuccin-mocha-colors)
   nil nil
   modus-catppuccin-mocha-mappings)
  "The entire palette of the `modus-catppuccin-mocha' theme.")

(defcustom modus-catppuccin-mocha-palette-overrides nil
  "Overrides for `modus-catppuccin-mocha-palette'.
Same as `modus-themes-common-palette-overrides', for this theme only."
  :type '(repeat (list symbol (choice symbol string)))
  :group 'modus-themes
  :link '(info-link "(modus-themes) Palette overrides"))

(defconst modus-catppuccin-mocha-custom-faces
  '(
    ;; Modus makes this bold with no color.  Emacs's default inherits
    ;; `font-lock-function-name-face', which Catppuccin colors blue.
    `(calendar-month-header ((,c :foreground ,fnname)))
    ;; Modus marks today with inverse video and a box here, but with bold and
    ;; an underline in the agenda (`org-agenda-date-today'); match the agenda.
    `(calendar-today ((,c :inherit bold :underline t)))
    ;; whitespace-mode faces that report problems.  No Catppuccin source.
    ;; Modus gives most of them only a foreground (`bg-space' is unspecified),
    ;; which is invisible on blank characters, and a background is hidden by
    ;; overlays such as Ediff's and the region.  A wavy `err' underline stays
    ;; visible on blank characters and composes with any background.
    ;; The faces that only visualize whitespace (`whitespace-space',
    ;; `whitespace-hspace', `whitespace-tab', `whitespace-newline') and
    ;; `whitespace-page-delimiter' keep the Modus definitions.
    `(whitespace-big-indent ((,c :underline (:style wave :color ,err))))
    ;; :extend as in the Emacs default, so that empty lines show it.
    `(whitespace-empty ((,c :underline (:style wave :color ,err) :extend t)))
    `(whitespace-indentation ((,c :underline (:style wave :color ,err))))
    `(whitespace-line ((,c :underline (:style wave :color ,err))))
    `(whitespace-missing-newline-at-eof ((,c :underline (:style wave :color ,err))))
    `(whitespace-space-after-tab ((,c :underline (:style wave :color ,err))))
    `(whitespace-space-before-tab ((,c :underline (:style wave :color ,err))))
    `(whitespace-trailing ((,c :underline (:style wave :color ,err))))
    ;; Core face for `show-trailing-whitespace', not used by whitespace-mode.
    ;; No Catppuccin source; same style as `whitespace-trailing'.
    `(trailing-whitespace ((,c :underline (:style wave :color ,err))))
    `(notmuch-search-date ((,c :inherit org-agenda-date)))
    `(notmuch-tree-match-date-face ((,c :inherit org-agenda-date)))
    `(notmuch-tree-no-match-date-face ((,c :inherit font-lock-comment-face))))
  "Faces where the Catppuccin port deviates from the Modus definitions.")

(defconst modus-catppuccin-mocha-custom-variables
  '(
    ;; vc-annotate: no Catppuccin source.  Shape per Info node
    ;; `(modus-themes) DIY Add support for vc-annotate': foreground colors,
    ;; eighteen 20-day steps up to 360 days, older lines in fg-dim.  The
    ;; manual's ramp, like the Emacs default, sweeps hue at constant
    ;; lightness, which gives no sense of order.  This one fades peach into
    ;; fg-dim instead, so newer lines are brighter and more saturated.  Peach
    ;; has no Catppuccin source; it was chosen for its look.  The steps in
    ;; between are blends computed as catppuccin/nvim's `blend', alpha
    ;; stepping from 1 to 0.
    ;;
    ;; The default of `vc-annotate-background-mode' is computed once, when
    ;; vc-annotate.el loads: nil on a dark frame, t on a light one.  Set it
    ;; so the map stays on the foreground if vc-annotate.el loaded under a
    ;; light theme.
    `(vc-annotate-background-mode nil)
    `(vc-annotate-very-old-color ,fg-dim) ; overlay1, style guide: Subtle
    `(vc-annotate-color-map
      '(( 20 . ,peach)
        ( 40 . "#f3b088") ; peach at 94% over overlay1
        ( 60 . "#ecad89") ; peach at 88% over overlay1
        ( 80 . "#e4ab8b") ; peach at 82% over overlay1
        (100 . "#dda88c") ; peach at 76% over overlay1
        (120 . "#d6a58d") ; peach at 71% over overlay1
        (140 . "#cfa28e") ; peach at 65% over overlay1
        (160 . "#c7a090") ; peach at 59% over overlay1
        (180 . "#c09d91") ; peach at 53% over overlay1
        (200 . "#b99a92") ; peach at 47% over overlay1
        (220 . "#b29793") ; peach at 41% over overlay1
        (240 . "#aa9595") ; peach at 35% over overlay1
        (260 . "#a39296") ; peach at 29% over overlay1
        (280 . "#9c8f97") ; peach at 24% over overlay1
        (300 . "#958c98") ; peach at 18% over overlay1
        (320 . "#8d8a9a") ; peach at 12% over overlay1
        (340 . "#86879b") ; peach at 6% over overlay1
        ;; Same as the manual: the autoscaling display modes (the default is
        ;; `fullscale') stretch the map so the oldest line matches this last
        ;; entry, never reaching `vc-annotate-very-old-color'.
        (360 . ,fg-dim))))
  "Variables the Catppuccin port sets on top of `modus-themes-custom-variables'.")

(modus-themes-theme
 'modus-catppuccin-mocha
 'modus-catppuccin-themes
 "Catppuccin Mocha built on the Modus themes."
 'dark
 'modus-catppuccin-mocha-palette
 nil
 'modus-catppuccin-mocha-palette-overrides
 'modus-catppuccin-mocha-custom-faces
 'modus-catppuccin-mocha-custom-variables)

;;; modus-catppuccin-mocha-theme.el ends here
