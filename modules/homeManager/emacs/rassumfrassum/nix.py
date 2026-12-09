from my_rass import common


def servers():
    return [
        # We no longer use https://github.com/oxalica/nil because
        # on 2026-12-09, a bug was discovered.
        # 1. nixd advertises save but does not handle textDocument/didSave.
        #    See https://github.com/nix-community/nixd/blob/2.9.5/nixd/lib/Controller/LifeTime.cpp#L96
        #    See https://github.com/nix-community/nixd/blob/2.9.5/nixd/lib/Controller/Support.cpp#L80-L86
        # 2. rass is buggy that it sends textDocument/didSave to all servers, not just the one who
        #    advertised save.
        #    See https://github.com/joaotavora/rassumfrassum/blob/v0.3.5/src/rassumfrassum/frassum.py#L298-L305
        # 3. nil, upon receiving the notification, will crash.
        #    nil does not handle textDocument/didSave, and the default handler of async-lsp breaks the main loop.
        #    See https://github.com/oxalica/async-lsp/blob/v0.2.4/src/router.rs#L64-L73
        #    See https://github.com/oxalica/nil/blob/2026-07-23/crates/nil/src/main.rs#L112-L113
        # 4. rass will crash because it does not know how to handle the crash of nil.
        #    See https://github.com/joaotavora/rassumfrassum/blob/v0.3.5/src/rassumfrassum/rassum.py#L586-L589
        #    See https://github.com/joaotavora/rassumfrassum/blob/v0.3.5/src/rassumfrassum/rassum.py#L717-L719
        # 5. It was observed that Eglot exited in Emacs.
        #
        # By not using nil, the problem was worked around.
        ["nixd"],
        common.harper(),
        common.typos(),
    ]


def logic_class():
    return common.NixdLogicClass
