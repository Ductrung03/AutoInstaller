# CHANGELOG

## 0.2.0 (in development)

- GUI (AutoIt) with views for Unattend, Apps, Drivers, Configure, Ventoy, Extract and Settings; English and Vietnamese; light and dark themes.
- `run.exe` orchestrates the installed PC: applications, Windows configuration, drivers, report. Applications run in parallel with retries and Windows Installer busy handling.
- Driver step (SDIO or Windows Update, restart-safe), Windows configuration and report ported from the 0.1.2 scripts.
- Mini-installers share `apps/lib.au3`; the setup file is downloaded safely (temporary name, `.zip` unpacked).
- `tools/Ventoy/extract.ps1` copies everything to a Ventoy USB drive with safety checks.
- Default partition layout: the Windows partition uses all the remaining space.
- Fixes found by installing in a VM and booting the real Ventoy USB end to end:
  - `extract.ps1` failed on files written to the USB root (`AutoInstaller.xml`, `Manual.xml`).
  - Driver step: updates are downloaded before they are installed (installing without downloading failed every update while the report said "installed"); a download with no progress for 10 minutes is abandoned; the summary counts what was really installed; the resumed run no longer fails copying its own script, and a failure still produces the report.
  - Google Chrome now uses the enterprise MSI (the old standalone URL returned 404); Zalo uses the current download host; `download.au3` exits with an error code and prints `FAILED` when a download fails.
  - WinRAR: its setup removed the desktop shortcut created right after it returned, so the installer now waits for the setup helpers; UniKey waits for its first start before the restart (no "previous instance" box); Notepad++, VLC and qBittorrent report 22 instead of 0 when the install cannot be verified.
  - Dead download links repaired for Visual Studio (`aka.ms/vs/17/release`) and LibreOffice (26.8.1). Still dead and left alone: Java (Oracle `javadl` link), Nilesoft Shell and Kaspersky: they need a decision on which product/source to use.
