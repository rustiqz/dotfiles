pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screen-recording state for the dev island's REC chip (bin/bin/screenrec).
//
// screenrec writes $XDG_RUNTIME_DIR/screenrec.json while a recording runs
// and deletes it afterwards. That file is the source of truth, not the IPC
// calls: the script pokes `qs ipc call rec refresh` after every start/stop
// and this re-reads the file. Reading on startup too means a `qs` reload
// mid-recording still shows the chip.
//
// No watchChanges: a FileView watch can't see a file that doesn't exist
// yet being created, and the file only exists while recording — the IPC
// poke is what actually drives it.
Singleton {
    id: root

    property bool active: false
    property int start: 0          // epoch seconds
    property string mode: ""       // region | screen | window
    property string audio: "none"  // none | system | mic
    property string file: ""

    // Seconds recorded so far, ticking only while recording.
    property int elapsed: 0
    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: root.active
        onTriggered: root.elapsed = Math.max(0, Math.floor(Date.now() / 1000) - root.start)
    }

    // "0:42", "12:05", "1:02:33"
    readonly property string clock: {
        const h = Math.floor(elapsed / 3600), m = Math.floor(elapsed / 60) % 60, s = elapsed % 60
        const pad = n => String(n).padStart(2, "0")
        return h ? `${h}:${pad(m)}:${pad(s)}` : `${m}:${pad(s)}`
    }

    // Emitted when a recording has been written, so the island can flash it.
    signal saved(string file)

    function stop() { Quickshell.execDetached(["screenrec", "stop"]) }

    function clear() { active = false; elapsed = 0; file = "" }

    FileView {
        id: stateFile
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/screenrec.json"
        printErrors: false            // missing = not recording, not an error
        onLoaded: {
            let s
            try { s = JSON.parse(text()) } catch (e) { root.clear(); return }
            root.start = s.start || 0
            root.mode = s.mode || ""
            root.audio = s.audio || "none"
            root.file = s.file || ""
            root.active = true
        }
        onLoadFailed: root.clear()
    }

    IpcHandler {
        target: "rec"
        // Re-read the state file (screenrec calls this on start and stop).
        function refresh(): void { stateFile.reload() }
        // A recording finished and was written to `path`.
        function saved(path: string): void {
            stateFile.reload()
            root.saved(path)
        }
        function state(): string { return root.active ? `recording ${root.clock}` : "idle" }
    }
}
