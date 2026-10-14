# REPORT

`report.ps1` reads the logs in `C:\AutoInstaller` (`setup-scripts.log`, `apps.log`, `confwin.log`, `drivers.log`) and the Windows setup logs in `C:\Windows\Setup\Scripts`, and writes `C:\AutoInstaller\report.md`.

`run.exe` runs it at the end of `--full` (the driver script runs it itself when it finishes, also after a restart). `run.exe --report` rebuilds it on demand.
