# DRIVERS

`install-drivers.ps1` is the driver step of `run.exe`. It needs an Internet connection and administrator rights.

1. If `drivers\sdio\SDIO*.exe` exists, [Snappy Driver Installer Origin](https://www.snappy-driver-installer.org/) installs the matching drivers (put the SDIO files there; they are not part of this repository).
2. Otherwise, or when SDIO fails, drivers and software updates are installed through the Windows Update Agent (retrying the search up to 3 times).
3. If Windows asks for a restart, a scheduled task resumes the script after the restart (up to 3 iterations) and removes itself when done. The task runs a local copy under `C:\AutoInstaller\resume`, so a changed USB drive letter does not matter.

The log is `C:\AutoInstaller\drivers.log`. The step can be switched off in the Drivers view (`config.ini`, `[Run] drivers=false`).
