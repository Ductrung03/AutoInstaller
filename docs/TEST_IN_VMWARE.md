# TESTING THE USB DRIVE IN VMWARE

Test the USB drive in a virtual machine before using it on a real PC.

## 1. Prepare the USB drive

1. Install [Ventoy](https://www.ventoy.net/) on the USB drive (`Ventoy2Disk.exe`).
2. Copy a Windows 11 ISO to `\Windows\Windows11\w11.iso` on the drive.
3. In the GUI (**Unattend**, **Apps**, **Configure**, **Drivers**) set what you want and **Save**; download the setup files in **Apps**.
4. **Extract**: tick *Dry run* first, read the list in the log panel, then *Copy to USB* (or `tools\Ventoy\extract.ps1`).

## 2. Boot the drive in a VM (physical disk)

VMware can boot a VM from the real USB drive, so the Ventoy menu behaves exactly as on a PC. This gives the VM raw access to the disk: pick the USB drive and nothing else.

1. Close every window that uses the USB drive and **take the drive offline** in Disk Management (right click the disk number -> Offline) or eject its volumes.
2. Run VMware Workstation **as Administrator**. Create a Windows 11 x64 VM with **UEFI** firmware (Secure Boot off), at least 4 GB RAM, 2 CPUs and a **new** 64 GB virtual disk (this is the disk Windows is installed on).
3. Edit the VM: *Add > Hard Disk > NVMe/SATA > Use a physical disk* > choose the **USB disk** (check its size and name in Disk Management first) > *Use entire disk*. Never choose your system disk.
4. Power on. In the Ventoy menu choose **Windows 11** and press **Enter**. Ventoy then shows the unattend choices; leave it: `AutoInstaller.xml` is selected automatically after 10 seconds.
5. Windows installs by itself (a TPM, Secure Boot or small RAM is no problem) on the first non-Ventoy disk, the 64 GB virtual disk. When it ends you see the desktop; a console window then installs the applications, configures Windows and installs drivers.

The VM must have an Internet connection (NAT) for the driver step.

## 3. Check the result

- `C:\AutoInstaller\report.md` summarises everything.
- Logs: `C:\AutoInstaller\apps.log`, `confwin.log`, `drivers.log`, `run.log`, `setup-scripts.log`.
- If something failed, run again from the installed Windows with `X:\AutoInstaller\run.exe --apps` (or `--confwin`, `--drivers`, `--report`) from an administrator prompt, where `X:` is the USB drive.

## 4. Real PC

Same drive: boot the PC from it (boot menu key such as F12), choose Windows 11, press Enter. **The first non-USB disk is erased** (use `Manual.xml` to choose the disk yourself).
