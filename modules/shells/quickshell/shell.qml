//@ pragma UseQApplication

// Entry point of the quickshell config, owned by the flake at
// modules/shells/quickshell/shell.qml (symlinked into ~/.config/quickshell by
// home-manager). Do not edit the home-dir copy: change the repo file
// and rebuild. quickshell live-reloads files on save for iteration.
import Quickshell
import Quickshell.Io
import qs.widgets

Scope {
    Bar {}

    // Remove once the real widgets replace it; see its header comment.
    // ThemeDemo {}

    // Rebuilds swap the config symlinks without quickshell's file watcher
    // noticing, so the module registers an xdg onChange hook that calls this
    // on switch (see quickshell.nix): qs ipc --any-display call shell reload
    IpcHandler {
        target: "shell"

        function reload() {
            Quickshell.reload(false);
            return "ok";
        }
    }
}
