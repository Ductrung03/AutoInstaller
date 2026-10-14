# CONFWIN

`configure-windows.ps1` applies the Windows settings listed in `config.ini` after the applications are installed (File Explorer, taskbar, Start menu, privacy and system options, desktop icons, wallpaper, Control Panel view, region and format). Every option is documented by the comment above it; the Configure view of the GUI shows the same comments and edits the values.

- `wallpaper` options take `Default`, a file next to the script (the example `wallpaper.png`) or an image URL.
- Log: `C:\AutoInstaller\confwin.log`. The script ends with a validation pass and reports `[VALIDATION] PASS/FAIL` lines that the report reads.
- The step can be switched off in the Configure view (root `config.ini`, `[Run] confwin=false`).
