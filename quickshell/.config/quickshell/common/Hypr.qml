pragma Singleton
import Quickshell
import Quickshell.Hyprland

// Hyprland dispatches in the Lua config's syntax.
//
// Since this repo moved to hyprland.lua (Hyprland 0.57), the IPC `dispatch`
// command no longer takes the old hyprlang form: `dispatch workspace 3` is
// evaluated as `return hl.dispatch(workspace 3)`, a Lua syntax error.
// Quickshell's Hyprland.dispatch() passes its string straight through, so
// every `Hyprland.dispatch("workspace 3")` in the shell silently did
// nothing (workspace clicks, "jump to agent", the launcher's @ windows).
// The argument has to be a Lua dispatcher expression, the same
// `hl.dsp.*` calls hypr/.config/hypr/keybinds.lua binds.
//
// Use these instead of calling Hyprland.dispatch() directly.
Singleton {
    // id: a workspace number, or a relative selector like "e+1".
    function workspace(id) {
        const arg = typeof id === "number" ? id : JSON.stringify(String(id))
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${arg} })`)
    }

    // address: a window address, with or without the 0x prefix.
    function focusWindow(address) {
        const a = "0x" + String(address).replace(/^0x/, "")
        Hyprland.dispatch(`hl.dsp.focus({ window = "address:${a}" })`)
    }
}
