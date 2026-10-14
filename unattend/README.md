# UNATTEND

| File | Purpose |
| :--- | :--- |
| `sample.xml` | Base template. Never overwritten; the GUI starts every export from it. |
| `AutoInstaller.xml` | Written by the Unattend view (Save): the selected partition mode. Ventoy selects it automatically after 10 seconds. |
| `Manual.xml` | Same settings, but Windows Setup asks which disk to use. |

Defaults: Windows 11 Pro, hardware checks bypassed (TPM, Secure Boot, RAM, CPU, storage, disk), disk 1 that is not the Ventoy USB wiped and partitioned as EFI 512 MB, MSR 16 MB and a Windows partition using all the remaining space, local account `Admin` with automatic logon, bloatware removed, BitLocker device encryption prevented.

At the first logon the template runs `run.exe --full` from the `\AutoInstaller` folder of whichever drive holds `autoinstaller.marker`.

**Most templates wipe the target disk.** Passwords are stored in plain text in the XML; keep the files private.
