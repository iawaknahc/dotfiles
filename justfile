set positional-arguments

# List all recipes
default:
    just --list --unsorted

# List tracked files. Additional arguments are forwarded to fd.
list-tracked *fd_arguments:
    #!/usr/bin/env bash
    set -euo pipefail
    comm -12 \
      <(git ls-files | sort) \
      <(fd --hidden --type file --strip-cwd-prefix "$@" | sort)

# Clean up any generated files
clean:
    rm -rf ./node_modules/

# Run `npm install`
npm-install:
    npm install

# Run necessary recipes.
setup: clean npm-install

# Run all checkers. Pyright and Basedpyright are not run because they are not turned on in Neovim.
check: harper typos codespell test elisp-checkdoc emacs-byte-compile shellcheck stylua-check ruff-check shfmt-check ruff-format-check nufmt-check pyrefly ty tsc-check prettier-json-check yamlfmt-lint tombi-format-check rumdl-check

# Run checker `elisp-checkdoc`
elisp-checkdoc:
    just list-tracked --ignore-file elisp-checkdoc-ignore --extension el | xargs elisp-checkdoc.el

# Run checker `shellcheck`
shellcheck:
    just list-tracked --extension sh | xargs shellcheck

# Run checker `shfmt --list`
shfmt-check:
    shfmt --list .

# Run checker `stylua --check`
stylua-check:
    find . -type f -name 'stylua.toml' -exec dirname {} \; | xargs stylua --check

# Run checker `ruff check`
ruff-check:
    ruff check

# Run checker `ruff format --check`
ruff-format-check:
    ruff format --check

# Run checker `nufmt --dry-run`
nufmt-check:
    just list-tracked --extension nu | xargs nufmt --dry-run

# Run checker `harper-cli-lint`
harper *FLAGS:
    just list-tracked \
      --extension js \
      --extension lua \
      --extension md \
      --extension nix \
      --extension py \
      --extension sh \
      --extension toml \
      --extension ts \
      --extension txt \
      --extension zig \
      --ignore-file harperignore | xargs harper-cli-lint --format compact {{FLAGS}}

# Run checker `typos`
typos:
    typos .

# Run checker `codespell` with respect to codespellignore
codespell *FLAGS:
    just list-tracked --ignore-file codespellignore | xargs codespell {{FLAGS}}

# Run checker `pyright`
pyright:
    pyright

# Run checker `basedpyright`
basedpyright:
    basedpyright

# Run checker `pyrefly`
pyrefly:
    pyrefly check --preset default --min-severity=info

# Run checker `ty`
ty:
    ty check

# --force is needed because tsc 7.0.2 reuses a stale tsconfig.tsbuildinfo
# even when tsconfig.json was modified.
# Run checker `tsc --build --force`
tsc-check:
    tsc --build --force

# Run checker `prettier --parser=json --check`
prettier-json-check:
    just list-tracked --extension json | xargs prettier --parser=json --check

# Run checker `yamlfmt -lint`
yamlfmt-lint:
    just list-tracked --extension yaml | xargs yamlfmt -lint -quiet

# Run checker `tombi format --check`
tombi-format-check:
    just list-tracked --extension toml | xargs tombi format --check

# Run checker `rumdl check`
rumdl-check:
    rumdl check .

# Run all formatters
format: shfmt stylua-fmt nufmt ruff-format ruff-isort prettier-json yamlfmt tombi-format rumdl-format

# Run formatter `shfmt --write --list`
shfmt:
    shfmt --write --list .

# Run formatter `stylua`
stylua-fmt:
    find . -type f -name 'stylua.toml' -exec dirname {} \; | xargs stylua

# Run formatter `nufmt`.
nufmt:
    just list-tracked --extension nu | xargs nufmt

# Run formatter `ruff format`.
ruff-format:
    ruff format

# Run formatter ruff-isort.
ruff-isort:
    ruff check --fix --fix-only --select=I001 --no-cache --exit-zero

# Run formatter `prettier --parser=json --write`
prettier-json:
    just list-tracked --extension json | xargs prettier --parser=json --write

# Run formatter `yamlfmt`
yamlfmt:
    just list-tracked --extension yaml | xargs yamlfmt

# Run formatter `tombi format`
tombi-format:
    just list-tracked --extension toml | xargs tombi format

# Run formatter `rumdl format`
rumdl-format:
    rumdl format .

# Copy the current config of Alfred to here for git-diff
alfred-rsync:
    rsync --recursive --delete ~/alfred/ ./modules/homeManager/alfred/alfred

# Undo the effect of `alfred-rsync`
alfred-clean:
    git clean -fx ./modules/homeManager/alfred/alfred

# Run all tests
test: nix-test lua-test emacs-test

# Run Nix unit tests
nix-test:
    nix-unit --flake '.#tests'

# Run Lua unit tests
lua-test:
    cd ./modules/homeManager/rime/ && busted

# Run Emacs ERT test
emacs-test:
    emacs --quick --batch \
      --load ert \
      --directory modules/homeManager/emacs/emacs.d/user-lisp \
      $(fd --type file --glob '*-tests.el' modules/homeManager/emacs/emacs.d/test | sort | sed 's/^/--load /') \
      --funcall ert-run-tests-batch-and-exit

# Each file is byte-compile in isolation, so previous requires will not affect the compilation.
# Run Emacs byte-compile.
emacs-byte-compile:
    find ./modules/homeManager/emacs/emacs.d/user-lisp -type f -name '*.el' \
      | xargs -n1 -P {{num_cpus()}} emacs --batch \
          --funcall package-activate-all \
          --directory ./modules/homeManager/emacs/emacs.d/user-lisp \
          --eval '(setq byte-compile-dest-file-function (lambda (_) (make-temp-file "emacs-byte-compile-")))' \
          --eval '(setq byte-compile-error-on-warn t)' \
          --funcall batch-byte-compile

# Update `flake.lock` without touching `android-nixpkgs`
flake-update:
    nix flake metadata --json | jq -r '.locks.nodes.root.inputs | keys | map(select(. != "android-nixpkgs")) | .[]' | xargs nix flake update

# Update all Unicode Nix packages
update-unicode *FLAGS:
    just update-UAX44-ucd {{FLAGS}}
    just update-UTS39-security {{FLAGS}}
    just update-UTS46-idna {{FLAGS}}
    just update-UTS51-emoji {{FLAGS}}
    just update-UTS58-linkification {{FLAGS}}
    just update-ucdxml-ucd-nounihan-flat {{FLAGS}}

# Update the Nix pkacage `cldr-json`
update-cldr-json *FLAGS:
    nix-update cldr-json --flake --version {{FLAGS}}

# Update the Nix package `UAX44-ucd`
update-UAX44-ucd *FLAGS:
    nix-update UAX44-ucd --flake --version {{FLAGS}}

# Update the Nix package `UTS39-security`
update-UTS39-security *FLAGS:
    nix-update UTS39-security --flake --version {{FLAGS}}

# Update the Nix package `UTS46-idna`
update-UTS46-idna *FLAGS:
    nix-update UTS46-idna \
        --subpackage Idna2008_txt \
        --subpackage IdnaMappingTable_txt \
        --subpackage IdnaTestV2_txt \
        --flake --version {{FLAGS}}

# Update the Nix package `UTS51-emoji`
update-UTS51-emoji *FLAGS:
    nix-update UTS51-emoji \
        --subpackage emoji-sequences_txt \
        --subpackage emoji-test_txt \
        --subpackage emoji-zwj-sequences_txt \
        --flake --version {{FLAGS}}

# Update the Nix package `UTS58-linkification`
update-UTS58-linkification *FLAGS:
    nix-update UTS58-linkification \
        --subpackage LinkBracket_txt \
        --subpackage LinkDetectionTest_txt \
        --subpackage LinkEmail_txt \
        --subpackage LinkFormattingTest_txt \
        --subpackage LinkTerm_txt \
        --flake --version {{FLAGS}}

# Update the Nix package `ucdxml-ucd-nounihan-flat`
update-ucdxml-ucd-nounihan-flat *FLAGS:
    nix-update ucdxml-ucd-nounihan-flat --flake --version {{FLAGS}}

# Update trivial packages to their latest version
update-trivial-packages:
    nix-update EmmyLua_spoon --flake --version branch=master
    nix-update nu_plugin_dt --flake --version branch=main
    nix-update nu_plugin_regex --flake --version branch=main
    nix-update alfred-workflow-switch-appearance --flake
    nix-update tree-sitter-numbat --flake --version branch=main
    nix-update nvim-colors --flake --version branch=main
    nix-update py2hy --flake
    nix-update beancount2ledger --flake
    nix-update autobean_refactor --flake
    nix-update autobean_format --flake
    nix-update pyxirr --flake
    nix-update rassumfrassum --flake
    nix-update librime-lua-typedef --flake --version branch=master
    nix-update librime-predict --flake --version branch=master
    nix-update words-hk-word-frequency-list --flake --version=2026-11-29
    nix-update words-hk-character-frequency-list --flake --version=2026-11-29
    nix-update busted-typedef --flake --version branch=main
    nix-update luassert-typedef --flake --version branch=main
    nix-update rime-cangjie --flake --version branch=master
    nix-update rime-cantonese --flake --version branch=main
    nix-update emacs-ecard --flake --version branch=main

# Generate a Rime directory for uploading to 倉輸入法 or 元書輸入法
prepare-rime-directory:
    rsync \
    --archive \
    --checksum \
    --delete \
    --delete-excluded \
    --copy-links \
    --exclude "*.userdb/" \
    --exclude .DS_Store \
    --exclude build/ \
    --exclude installation.yaml \
    --exclude sync/ \
    ~/Library/Rime/ \
    ./runtime/
