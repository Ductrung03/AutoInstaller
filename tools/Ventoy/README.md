# VENTOY

`AutoInstaller/` holds the Ventoy configuration (`ventoy.json`), the boot menu theme and the Cascadia Code fonts; they are copied to `\ventoy` on the USB drive.

`extract.ps1` prepares a Ventoy USB drive (the Extract view runs it):

```powershell
.\tools\Ventoy\extract.ps1 -DryRun       # list what would be copied
.\tools\Ventoy\extract.ps1               # detect the Ventoy drive, compile, copy
.\tools\Ventoy\extract.ps1 -Drive F: -NoBuild
```

It refuses any drive that is not a removable USB disk or sits on a system disk, and never deletes files. Install Ventoy on the USB drive first (`Ventoy2Disk.exe`) and copy a Windows 11 ISO to `\Windows\Windows11\w11.iso`.
