# <img src="gui/assets/icons/AutoInstaller.ico" width="32" height="32" valign="bottom" /> AutoInstaller

![Version](https://img.shields.io/badge/version-0.2.0-blue)
![License](https://img.shields.io/badge/license-MIT-green)
![Platform](https://img.shields.io/badge/platform-Windows-lightgrey)
![Status](https://img.shields.io/badge/status-in_development-orange)

AutoInstaller prepares a Ventoy USB drive for a fresh Windows installation, then installs selected applications, applies Windows settings, installs drivers and generates a report after the first logon. An AutoIt GUI manages the configuration; AutoIt and PowerShell run the post-installation steps.

**Status:** v0.2.0 is in development. The USB workflow has been tested in VMware, including an offline installation with six applications. Real hardware testing is still pending. Windows 10 templates are included, but the recorded end-to-end tests cover Windows 11.

## Contents

- [Hướng dẫn sử dụng tiếng Việt (Markdown)](docs/HUONG_DAN_SU_DUNG_VI.md)
- [Hướng dẫn sử dụng tiếng Việt (Word)](docs/HUONG_DAN_SU_DUNG_VI.docx)
- [Why AutoInstaller](#why-autoinstaller)
- [Features](#features)
- [GUI screenshots](#gui-screenshots)
- [Project structure](#project-structure)
- [Getting started](#getting-started)
- [Configuration and execution](#configuration-and-execution)
- [Reports and troubleshooting](#reports-and-troubleshooting)
- [Development](#development)
- [Known limitations](#known-limitations)
- [References](#references)
- [License and third-party software](#license-and-third-party-software)
- [Contributing](#contributing)

## Why AutoInstaller

Instead of distributing a cloned Windows image with preinstalled software and drivers, AutoInstaller starts from a Windows ISO and applies the settings and installers you select. The configuration and scripts can be inspected and adjusted before deployment.

## Features

- **Configuration GUI:** Home, Unattend, Apps, Configure, Drivers, Ventoy, Extract, Settings and Help pages; English and Vietnamese translations; light and dark themes.
- **Unattended setup:** Windows edition, regional settings, keyboard layout, accounts, disk layout, hardware-check bypass options, privacy settings and bloatware removal. Saving generates both automatic and manual disk-selection templates for Windows 11 and Windows 10.
- **Applications:** selection, downloads and desktop shortcuts configured in the GUI. The runner supports parallel installation, retries, timeouts and Windows Installer busy handling. Each application has its own mini-installer sharing `apps/lib.au3`.
- **Offline packages:** downloaded installers are copied to the USB drive. Office 2016 can use a local Office Deployment Tool source; fonts and WinRAR license files are supplied separately by the user.
- **Windows configuration:** File Explorer, taskbar, Start menu, privacy, desktop icons, wallpaper, region and other settings from `confwin/config.ini`.
- **Drivers:** SDIO when available, with Windows Update fallback. The driver step supports restart and resume using a local copy and a scheduled task.
- **USB preparation:** build the deployment executables, copy selected application folders and configuration, install the Ventoy menu assets, and copy a Windows ISO from the GUI. Dry run previews the deployment copy.
- **Reporting:** `C:\AutoInstaller\report.md` collects setup, application, Windows configuration and driver results.

## GUI screenshots

Captured from the current AutoIt GUI. The selected applications, package readiness and USB status reflect the preparation PC at capture time; they are not installation results.

| Home — light theme | Home — dark theme |
| :---: | :---: |
| [![Home in the light theme](docs/preview/gui-home-light.png)](docs/preview/gui-home-light.png) | [![Home in the dark theme](docs/preview/gui-home-dark.png)](docs/preview/gui-home-dark.png) |

| Unattend settings | Application selection |
| :---: | :---: |
| [![Windows edition and regional settings](docs/preview/gui-unattend-light.png)](docs/preview/gui-unattend-light.png) | [![Application selection, shortcuts and package readiness](docs/preview/gui-apps-light.png)](docs/preview/gui-apps-light.png) |

| Windows configuration | USB preparation |
| :---: | :---: |
| [![Post-installation Windows settings](docs/preview/gui-configure-light.png)](docs/preview/gui-configure-light.png) | [![USB selection, dry run and Windows ISO copy](docs/preview/gui-extract-light.png)](docs/preview/gui-extract-light.png) |

Click a screenshot to view it at full size.

### Ventoy theme previews

The Ventoy menu uses the [LuckyBoot neon theme](tools/Ventoy/AutoInstaller/theme/LuckyBoot) with the four-leaf clover logo and [ventoy.json](tools/Ventoy/AutoInstaller/ventoy.json). These previews link directly to the background assets used by the current theme, separately from the configuration GUI. They are background previews, not boot screenshots: Ventoy draws the menu entries, selection and countdown over them at boot.

| LuckyBoot neon — 16:9 (1920 × 1080) | LuckyBoot neon — 4:3 (1024 × 768) |
| :---: | :---: |
| [![Current LuckyBoot neon background at 1920 × 1080](tools/Ventoy/AutoInstaller/theme/LuckyBoot/neon_1920x1080.jpg)](tools/Ventoy/AutoInstaller/theme/LuckyBoot/neon_1920x1080.jpg) | [![Current LuckyBoot neon background at 1024 × 768](tools/Ventoy/AutoInstaller/theme/LuckyBoot/neon_1024x768.jpg)](tools/Ventoy/AutoInstaller/theme/LuckyBoot/neon_1024x768.jpg) |

## Project structure

```text
AutoInstaller/
|-- AutoInstaller.au3       Configuration GUI entry point
|-- run.au3                 Post-installation orchestrator (compiled as run.exe)
|-- config.ini              Enable/disable apps, Windows configuration and drivers
|-- autoinstaller.marker    Locate the deployment folder across drive letters
|-- gui/
|   |-- views/              GUI pages
|   |-- modules/            Configuration, XML, INI, translation and UI helpers
|   `-- assets/             Translations, themes, CSV datasets and icons
|-- apps/                   App configuration, downloader, runner and mini-installers
|-- confwin/                Windows configuration script and config.ini
|-- drivers/                Driver script and optional sdio/ payload
|-- report/                 Markdown report generator
|-- unattend/               Sample and generated Windows 11/10 answer files
|-- tools/
|   |-- AutoInstaller/      AutoIt checks/build and Python resource managers
|   `-- Ventoy/             USB copy script, Ventoy configuration and theme tools
|-- docs/                   Previews and VMware testing instructions
`-- CHANGELOG.md            Changes and recorded testing
```

## Getting started

### Requirements

On the preparation PC:

- Windows with AutoIt3, including its x64 interpreter and compiler, and Windows PowerShell 5.1.
- A USB drive with Ventoy already installed and enough space for your ISO and selected installers.
- Your own Windows ISO. The default menu paths are listed below.
- Internet access to download application packages. Some installers also download components during installation.
- Python if you want to use the development resource managers.

The deployment executables are built for x64. An ARM64 option in the answer-file editor does not establish ARM64 support for the complete workflow.

### Prepare the configuration and USB

1. From the repository root, launch the GUI:

   ```powershell
   & "${env:ProgramFiles(x86)}\AutoIt3\AutoIt3_x64.exe" .\AutoInstaller.au3
   ```

   The VS Code task **AutoInstaller: Run** launches the same entry point.

2. In **Unattend**, review the edition, language, accounts, disk layout, privacy and removal options. The selected edition must match the ISO. Save the settings.
3. In **Apps**, select applications and shortcuts, then download their setup files. Supply local packages for entries without a download URL. Adjust **Configure** and **Drivers**, then use **Save all**.
4. In **Extract**, select the Ventoy USB drive. Run **Dry run**, review the log, then use **Copy to USB**. This builds `run.exe` and the application mini-installers and copies the deployment files.
5. Use **Copy Windows ISO...** and specify whether the image is Windows 10 or Windows 11. Alternatively, copy it manually to the corresponding path:

   | Image | Path on the USB drive |
   | --- | --- |
   | Windows 11 | `\Windows\Windows11\w11.iso` |
   | Windows 10 | `\Windows\Windows10\w10.iso` |

6. Test the drive in a VM before deploying to a physical PC. See [Testing the USB drive in VMware](docs/TEST_IN_VMWARE.md).

**Disk selection matters:** automatic partitioning can erase the selected target disk. Review the generated answer files before booting. Choose `Manual.xml` (Windows 11) or `Manual10.xml` (Windows 10) in Ventoy when you want Windows Setup to ask for the disk.

### Install on the target PC

Boot from the USB drive and choose the Windows image. Ventoy offers the automatic and manual answer files; the automatic template is selected after 10 seconds by the default configuration.

After Windows setup and the first logon, `run.exe --full` starts from the USB drive:

```text
Applications -> Windows configuration -> Drivers -> Report
```

Keep the USB connected while its files are needed. The driver step requires Internet access and may restart the PC. Without Internet access, it is skipped and recorded in the results; an offline application installation still requires every selected package and its dependencies to be available locally.

## Configuration and execution

| File | Purpose |
| --- | --- |
| `config.ini` | `[Run] apps`, `confwin` and `drivers` switches for `--full` |
| `apps/config.ini` | App selection, setup filenames, URLs, shortcuts, concurrency, retries and timeouts |
| `confwin/config.ini` | Post-installation Windows settings |
| `gui/config.ini` | GUI preferences |
| `unattend/AutoInstaller.xml`, `unattend/Manual.xml` | Windows 11 answer files generated by the GUI |
| `unattend/AutoInstaller10.xml`, `unattend/Manual10.xml` | Windows 10 answer files generated with the same settings and adjusted edition names |
| `tools/Ventoy/AutoInstaller/ventoy.json` | Ventoy aliases, theme and automatic answer-file selection |

The USB payload contains `\AutoInstaller\` for the runner and selected application folders, the four answer files at the drive root, and the menu assets under `\ventoy\`. The marker file allows the scripts to locate the payload even if the USB drive letter changes. The configuration GUI is not part of this payload.

The copy script preserves unrelated files and backs up an existing `ventoy.json` as `ventoy.json.bak`; existing deployment files can be overwritten. It does not remove stale application folders from previous copies.

For a command-line preview from the repository root, replace `F:` with your USB drive:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/Ventoy/extract.ps1 -Drive F: -DryRun
```

Dry run prevents writes to the USB, but still builds local executables by default. Add `-NoBuild` only when those executables already exist. The script checks that the destination is on a USB disk and is not a system/boot disk. ISO copying is a separate GUI action or manual step.

On the **target/test PC**, an elevated prompt can run `X:\AutoInstaller\run.exe` with `--apps`, `--confwin`, `--drivers` or `--report` to repeat an individual step. Replace `X:` with the USB drive letter. `--full` reads the root step switches; individual modes run their requested step directly. `--no-pause` disables the final prompt.

### Local application files

- **Office2016:** place `bin.exe`, `configuration-x64.xml` and `Office\Data` under `apps/Office2016/`. The mini-installer sets `SourcePath` to its own directory at runtime. This payload is not included in Git.
- **MicrosoftOffice:** uses the Office Deployment Tool package and the bundled ODT configuration files; downloading the deployment tool alone does not make the Office installation offline.
- **Fonts:** place your font files in `apps/Fonts/`.
- **WinRAR:** supply your own `apps/WinRAR/rarreg.key`; see [rarreg.key.example](apps/WinRAR/rarreg.key.example).
- **SDIO:** supply its files under `drivers/sdio/`. The current driver workflow still checks for Internet connectivity.

See [apps/README.md](apps/README.md) for mini-installer arguments, exit codes and application details.

## Reports and troubleshooting

Check `C:\AutoInstaller\report.md` after installation. Logs in the same directory include `run.log`, `apps.log`, `confwin.log`, `drivers.log` and `setup-scripts.log`, depending on which steps ran. The report also reads Windows setup logs under `C:\Windows\Setup\Scripts`.

- Missing application setup: check **Apps**, its configured `setup_file` and the files copied to the USB.
- Failed application: inspect `apps.log`; the runner records installed, already installed, failed and disabled results.
- Windows settings: inspect the `[VALIDATION] PASS/FAIL` lines in `confwin.log`.
- Drivers or restart/resume: inspect `drivers.log` and the final report.

## Development

Run commands from the repository root:

```powershell
# Check AutoIt entry points; errors or warnings produce a nonzero exit code
powershell -NoProfile -ExecutionPolicy Bypass -File tools/AutoInstaller/au3check.ps1

# Compile the target-PC runner and application mini-installers
powershell -NoProfile -ExecutionPolicy Bypass -File tools/AutoInstaller/build.ps1

# Audit the corresponding resources after editing them
python tools/AutoInstaller/i18n_manager.py audit
python tools/AutoInstaller/theme_manager.py audit
python tools/AutoInstaller/data_manager.py audit
```

Both PowerShell development scripts accept `-AutoItDir` for a non-default AutoIt installation. To compile the GUI as `AutoInstaller.exe`, use the separate VS Code task **AutoInstaller: Build**.

Use the existing translation and theme modules for GUI changes; keep `en-us.json` and `vi-vn.json` aligned. Do not commit downloaded installers, compiled executables, logs, private license files or real account credentials. Check generated answer files for personal data before sharing them.

Syntax checks and resource audits do not validate a complete Windows installation. Use a disposable VM for installation tests; running the application, configuration or driver steps changes the machine.

## Known limitations

- Real hardware validation remains pending. See [CHANGELOG.md](CHANGELOG.md) for recorded changes and VM results.
- The included application catalog is broader than the tested installation set. Not every mini-installer has been verified end to end.
- Download URLs and vendor silent-install behavior may change. The changelog records unresolved download sources for Java, Nilesoft Shell and Kaspersky; verify or supply those packages before deployment.
- Offline deployment depends on the selected installers and their dependencies. The driver step currently needs Internet access.
- Windows 10 templates are included; their presence does not establish the same test coverage as Windows 11.

## References

- [Ventoy plugin documentation](https://www.ventoy.net/en/plugin_entry.html)
- [Schneegans Windows Unattend Generator](https://schneegans.de/windows/unattend-generator/)
- [Microsoft unattended Windows setup reference](https://learn.microsoft.com/en-us/windows-hardware/customize/desktop/unattend/)
- [AutoIt documentation](https://www.autoitscript.com/wiki/)
- [Snappy Driver Installer Origin](https://www.snappy-driver-installer.org/)
- [GRUB2 theme icons](https://www.gnome-look.org/p/2206122)
- [Cascadia Code fonts](https://fonts.google.com/specimen/Cascadia+Code)

## License and third-party software

AutoInstaller is published under the [MIT License](LICENSE.md). Windows, Office and other third-party applications retain their own licenses. Supply valid licenses where required; installing software through AutoInstaller does not grant a license or activate it. Use your own authorized installation sources and license files.

## Contributing

This is a hobby project maintained by [1172005thinh](https://github.com/1172005thinh) (Hung Thinh Nguyen). Maintenance and release schedules are not guaranteed.

When reporting a problem or proposing a change, include the affected component, reproduction steps and relevant logs with credentials and personal information removed. State whether it was tested in a VM or on physical hardware.
