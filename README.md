# pin-script-to-taskbar

Windows only lets you pin .exe files to the taskbar. This adds a "Pin to taskbar" entry to the right-click menu of .bat, .cmd and .py files: it creates a temporary exe with the same name in a temp folder, you pin that one, and the script then rewrites the pinned shortcut to run cmd.exe (or pythonw.exe) with the real script and gives it its own AppUserModelID so several pinned scripts don't end up sharing one icon.

## Files

- `AddPinToTaskbarMenu.reg` — right-click entries for .bat, .cmd, .py, plus a fallback for .py files that are associated with another editor. The command inside points at `C:\Tools\PinToTaskbar\PinToTaskbar.ps1`; if the script lives somewhere else, change that path before importing.
- `PinToTaskbar.ps1` — creates the stub, waits for the pin, rewrites the shortcut, cleans up.

## Usage

1. Copy `PinToTaskbar.ps1` to `C:\Tools\PinToTaskbar\` (or edit the path in the .reg).
2. Import `AddPinToTaskbarMenu.reg`.
3. Right-click a script, choose 固定到任务栏, pin the temporary exe in the Explorer window that opens, then click OK in the message box.

## Notes

- Needs PowerShell 5.1, which is already there on Windows 10/11.
- Pinned .py scripts run with `pythonw.exe`, so Python has to be in PATH.
- It does not restart Explorer; it broadcasts WM_SETTINGCHANGE for TraySettings and Environment instead.
