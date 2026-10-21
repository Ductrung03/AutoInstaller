# Graph Report - AutoInstaller  (2026-10-15)

## Corpus Check
- 35 files · ~1,944,888 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 635 nodes · 1124 edges · 89 communities (67 shown, 22 thin omitted)
- Extraction: 94% EXTRACTED · 5% INFERRED · 0% AMBIGUOUS · INFERRED: 61 edges (avg confidence: 0.84)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- GUI Core & App Shell
- Data Module & CSV
- Python Tool Imports
- Changelog & Release Notes
- i18n Manager
- App Downloader
- Data Manager
- Office Installer
- Driver Install Script
- PotPlayer Installer
- Apps Subsystem Docs
- Windows Configuration Script
- Ventoy Theme Previews
- USB Extract Script
- Apps Runner
- Fonts & LibreOffice Installers
- url
- Zalo Installer
- Python Installer
- qBittorrent Installer
- Tailscale Installer
- TeamViewer Installer
- UltraViewer Installer
- VisualStudio Installer
- VLC Installer
- VSCode Installer
- WinRAR Installer
- WireGuard Installer
- yt-dlp Installer
- MPC-HC Installer
- 7z Installer
- Brave Installer
- Discord Installer
- Docker Installer
- Git Installer
- GoogleChrome Installer
- Java Installer
- Kaspersky Installer
- MSYS2 Installer
- OBS Installer
- Shell Installer
- VCRedist Installer
- manifest.json
- Brave
- Discord
- Docker
- Fonts
- Git
- GoogleChrome
- Java
- Kaspersky
- LibreOffice
- MicrosoftOffice
- MPC-HC
- MSYS2
- Notepad++
- OBS
- PotPlayer
- Python
- qBittorrent
- Shell
- Tailscale
- TeamViewer
- UltraViewer
- Unikey
- VisualStudio
- VLC
- VSCode
- WinRAR
- WireGuard
- yt-dlp
- Zalo
- Windows desktop wallpaper configuration
- docs/README.md (empty)
- LICENSE.md
- Log Format [YYYY-MM-DD HH:MM:SS] [AppNam
- Setup Path Resolution (@ScriptDir fallba
- AutoInstaller (fresh Windows 11 automati
- Path
- tools/AutoIt/README.md (empty)
- tools/Ventoy/AutoInstaller/README.md (em

## God Nodes (most connected - your core abstractions)
1. `i18nGet()` - 41 edges
2. `apps` - 32 edges
3. `viewUnattendHandleEvent()` - 28 edges
4. `appSetStatus()` - 20 edges
5. `viewUnattendCreate()` - 18 edges
6. `Mini-installer exit codes` - 18 edges
7. `I18nManager` - 18 edges
8. `ThemeManager` - 17 edges
9. `viewUnattendPopulateFromDict()` - 15 edges
10. `appApplyTheme()` - 13 edges

## Surprising Connections (you probably didn't know these)
- `[APP] structured log line in apps.log` --shares_data_with--> `report.ps1 report generator`  [EXTRACTED]
  apps/README.md → report/README.md
- `appApplyLanguage()` --calls--> `i18nGet()`  [EXTRACTED]
  AutoInstaller.au3 → gui/modules/i18n.au3
- `appApplyLanguage()` --calls--> `viewAppsApplyLang()`  [EXTRACTED]
  AutoInstaller.au3 → gui/views/apps.au3
- `appApplyLanguage()` --calls--> `viewUnattendApplyLang()`  [EXTRACTED]
  AutoInstaller.au3 → gui/views/unattend.au3
- `appApplyTheme()` --calls--> `scrollSetViewportBkColor()`  [EXTRACTED]
  AutoInstaller.au3 → gui/modules/scroll.au3

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Apps install pipeline: config.ini queue -> process pool -> super-installer dispatch -> per-app script** — apps_run__buildtargetqueue, apps_run__runtargetqueue [EXTRACTED 1.00]
- **Live language/theme re-apply across all views** — autoinstaller_appsetlanguage, autoinstaller_appsettheme, autoinstaller_appapplylanguage, autoinstaller_appapplytheme, gui_views_home_viewhomeapplylang, gui_views_unattend_viewunattendapplylang, gui_views_apps_viewappsapplylang, gui_views_drivers_viewdriversapplylang, gui_views_confwin_viewconfwinapplylang, gui_views_ventoy_viewventoyapplylang, gui_views_extract_viewextractapplylang, gui_views_settings_viewsettingsapplylang, gui_views_help_viewhelpapplylang [EXTRACTED 1.00]
- **appView toolbar dispatch to view<X>ToolBar** — autoinstaller_appview, gui_views_home_viewhometoolbar, gui_views_unattend_viewunattendtoolbar, gui_views_apps_viewappstoolbar, gui_views_drivers_viewdriverstoolbar, gui_views_confwin_viewconfwintoolbar, gui_views_ventoy_viewventoytoolbar, gui_views_extract_viewextracttoolbar, gui_views_settings_viewsettingstoolbar, gui_views_help_viewhelptoolbar [EXTRACTED 1.00]
- **Persisted language/theme preferences applied live** — gui_modules_config_configload, gui_modules_config_configsave, gui_modules_i18n_i18nload, gui_modules_i18n_i18nget, gui_modules_theme_themeload, gui_modules_theme_themecolor [INFERRED 0.75]
- **Skeleton template installers marked untested in apps/README.md** — apps_tailscale_install, apps_visualstudio_install, apps_wireguard_install, apps_yt_dlp_install [INFERRED 0.85]
- **Empty placeholder scripts on main pending port from origin/dev** — run [INFERRED 0.85]
- **Unattend XML <-> Dictionary round-trip (import/export via XPath + CSV lookup)** — gui_modules_import_unattendimportfromfile, gui_modules_export_unattendexporttofile, gui_modules_xml_xmlcreatedoc, gui_modules_xml__xmlgettext, gui_modules_xml__xmlsettext, gui_modules_data_datalookup [INFERRED 0.85]
- **Duplicated _Log helper reimplemented in every per-app installer** — apps_potplayer_install__log, apps_python_install__log, apps_shell_install__log, apps_tailscale_install__log, apps_teamviewer_install__log, apps_ultraviewer_install__log, apps_unikey_install__log, apps_vcredist_install__log, apps_vlc_install__log, apps_vscode_install__log, apps_visualstudio_install__log, apps_winrar_install__log, apps_wireguard_install__log, apps_zalo_install__log, apps_qbittorrent_install__log, apps_yt_dlp_install__log [INFERRED 0.95]
- **Per-app mini-installer near-duplicate template (header, duplicated include block, _Is<App>Installed/_WaitFor<App>/_CreateDesktopShortcut/_Log helpers, exit codes 0/10/2x)** — apps_potplayer_install, apps_python_install, apps_shell_install, apps_tailscale_install, apps_teamviewer_install, apps_ultraviewer_install, apps_unikey_install, apps_vcredist_install, apps_vlc_install, apps_vscode_install, apps_visualstudio_install, apps_winrar_install, apps_wireguard_install, apps_zalo_install, apps_qbittorrent_install, apps_yt_dlp_install [INFERRED 0.95]
- **Unattend XML <-> Dictionary <-> controls flow** — gui_views_unattend_viewunattendloadvalues, gui_views_unattend_viewunattendsavevalues, gui_views_unattend_viewunattendcollecttodict, gui_views_unattend_viewunattendpopulatefromdict, gui_modules_export_unattendexporttofile, gui_modules_import_unattendimportfromfile [INFERRED 0.95]
- **run.exe --full chain: apps, confwin, drivers, report** — apps_readme_apps_subsystem, confwin_readme_configure_windows, drivers_readme_install_drivers, report_readme_report_ps1 [EXTRACTED 1.00]
- **Unattend template set** — unattend_readme_sample_xml, unattend_readme_autoinstaller_xml, unattend_readme_manual_xml [EXTRACTED 1.00]
- **Developer tooling set** — tools_autoinstaller_au3check, tools_autoinstaller_build, tools_autoinstaller_readme_python_managers [EXTRACTED 1.00]

## Communities (89 total, 22 thin omitted)

### Community 0 - "GUI Core & App Shell"
Cohesion: 0.08
Nodes (57): appApplyLanguage(), appApplyTheme(), appSetLanguage(), appSetTheme(), appView(), configLoad(), configSave(), i18nLoad() (+49 more)

### Community 1 - "Data Module & CSV"
Cohesion: 0.11
Nodes (53): appSetStatus(), _dataParseCsvLine(), dataGetColumnList(), dataGetCsvPath(), dataGetRowCount(), dataLoadCsv(), dataLookup(), unattendExportToFile() (+45 more)

### Community 2 - "Python Tool Imports"
Cohesion: 0.06
Nodes (35): argparse, collections, csv, json, os, pathlib, re, sys (+27 more)

### Community 3 - "Changelog & Release Notes"
Cohesion: 0.07
Nodes (35): Office2016 offline installer, New flat GUI look (ui.au3), Changelog 0.2.0 (in development), Fixes found by VM end-to-end test, configure-windows.ps1 and config.ini, Validation pass ([VALIDATION] PASS/FAIL), Testing the USB drive in VMware, VM booting from physical USB disk (+27 more)

### Community 4 - "i18n Manager"
Cohesion: 0.09
Nodes (18): Path, find_workspace_root(), I18nManager, main(), Load all *.json files in gui/assets/langs/., Scan all .au3 files in workspace for i18nGet() calls., Identify: 1. Keys used in code but missing in at least one lang file. 2. Keys…, Check line counts across all lang JSON files. (+10 more)

### Community 5 - "App Downloader"
Cohesion: 0.23
Nodes (22): download.au3 CLI modes (update | all | <AppId>), downloadApp(), downloadGetAppsDir(), downloadGetAppSetupPath(), downloadGetAppVersion(), downloadGetConfigPath(), downloadGetManifestPath(), downloadIsAppReady() (+14 more)

### Community 6 - "Data Manager"
Cohesion: 0.16
Nodes (13): DataManager, find_workspace_root(), main(), Path, Sort data rows by first column (A-Z), case-insensitive with tie-breaker., Sort CSV file(s) according to their first column by A-Z., Audit CSV files for sorting order, duplicates, and integrity., Display summary table of all CSV datasets. (+5 more)

### Community 7 - "Office Installer"
Cohesion: 0.25
Nodes (8): Inconsistency: Notepad++ and MicrosoftOffice exit 0 on verification timeout instead of 22, _GetOffice16Dir(), _IsOffice2024Installed(), _WaitForOffice2024(), Office Deployment Tool /configure full_en.xml, _GetNotepadPlusPlusExe(), _IsNotepadPlusPlusInstalled(), _WaitForNotepadPlusPlus()

### Community 8 - "Driver Install Script"
Cohesion: 0.29
Nodes (6): Apply-WindowsUpdatePolicyAndServices(), Complete-DriverInstallation(), Invoke-SdioDriverInstallation(), Register-DriverResumeTask(), Set-WindowsUpdatePolicy(), Write-DriverLog()

### Community 9 - "PotPlayer Installer"
Cohesion: 0.36
Nodes (7): _CreateDesktopShortcut(), _GetPotPlayerExe(), _HandlePotPlayerPopups(), _IsPotPlayerInstalled(), _Log(), _ReadProcessOutput(), _WaitForPotPlayer()

### Community 10 - "Apps Subsystem Docs"
Cohesion: 0.25
Nodes (9): Application catalog (31 apps), [APP] structured log line in apps.log, Applications subsystem (apps/), apps/config.ini (single source of truth), apps/download.au3, Recommended Applications for Future Expansion, apps/lib.au3 shared library, Mini-installer interface standard (install.au3) (+1 more)

### Community 11 - "Windows Configuration Script"
Cohesion: 0.36
Nodes (7): Assert-Reg(), Get-IniBool(), Get-IniList(), Get-IniValue(), Import-IniFile(), Set-RegValue(), Write-Log()

### Community 12 - "Ventoy Theme Previews"
Cohesion: 0.22
Nodes (9): Dark 16:9 boot menu preview (Ventoy theme), Boot menu entries: DLCBoot 2022, Kali Linux, Ubuntu 24.04, Ubuntu Server (selected), Windows 10 21H2, Windows 11 24H2, Side branding panel: 1172005thinh avatar, signature, HungThinhCloud QR, Translucent rounded glass panel design on dark wallpaper, Key hints bar: [enter] [s]ettings [c]onsole, Ventoy boot menu theme preview (light background), Dark boot menu panel with OS entries (DLCBoot, Kali, Ubuntu, Windows 10/11), Theme author card (1172005thinh, HungThinhCloud, QR code) (+1 more)

### Community 13 - "USB Extract Script"
Cohesion: 0.31
Nodes (4): Copy-One(), Copy-Tree(), Stop-Extract(), Write-Info()

### Community 14 - "Apps Runner"
Cohesion: 0.29
Nodes (6): _BuildTargetQueue(), _LogRunner(), _RunTargetQueue(), Known gap: run.au3 marks every finished worker 'success' without reading exit code; max_iteration unused, MSI serialization in process pool (one msiexec at a time), run.au3 (empty)

### Community 15 - "Fonts & LibreOffice Installers"
Cohesion: 0.33
Nodes (5): install_fonts.ps1 PowerShell helper (-FontDir -ResultFile -LogFile -CleanBroken), _IsLibreOfficeInstalled(), _WaitForLibreOffice(), Mini-installer exit codes, Mini-Installer Interface Standard (params: setup, shortcut, clean, log)

### Community 16 - "url"
Cohesion: 0.29
Nodes (7): url, version, apps, 7z, VCRedist, url, version

### Community 17 - "Zalo Installer"
Cohesion: 0.48
Nodes (5): _CreateDesktopShortcut(), _GetZaloExecutable(), _IsZaloInstalled(), _Log(), _WaitForZalo()

### Community 18 - "Python Installer"
Cohesion: 0.53
Nodes (4): _CreateDesktopShortcut(), _GetInstalledPythonPath(), _IsPythonInstalled(), _WaitForPython()

### Community 19 - "qBittorrent Installer"
Cohesion: 0.53
Nodes (4): _CreateDesktopShortcut(), _GetqBittorrentExe(), _IsqBittorrentInstalled(), _WaitForqBittorrent()

### Community 20 - "Tailscale Installer"
Cohesion: 0.53
Nodes (5): apps/Tailscale/install.au3 (skeleton template, untested), _CreateDesktopShortcut(), _GetTailscaleDir(), _IsTailscaleInstalled(), _WaitForTailscale()

### Community 21 - "TeamViewer Installer"
Cohesion: 0.53
Nodes (4): _CreateDesktopShortcut(), _GetTeamViewerExe(), _IsTeamViewerInstalled(), _WaitForTeamViewer()

### Community 23 - "VisualStudio Installer"
Cohesion: 0.47
Nodes (4): apps/VisualStudio/install.au3 (skeleton template, untested), _GetVisualStudioDir(), _IsVisualStudioInstalled(), _WaitForVisualStudio()

### Community 24 - "VLC Installer"
Cohesion: 0.53
Nodes (4): _CreateDesktopShortcut(), _GetVLCExe(), _IsVLCInstalled(), _WaitForVLC()

### Community 27 - "WireGuard Installer"
Cohesion: 0.53
Nodes (5): apps/WireGuard/install.au3 (skeleton template, untested), _CreateDesktopShortcut(), _GetWireGuardDir(), _IsWireGuardInstalled(), _WaitForWireGuard()

### Community 28 - "yt-dlp Installer"
Cohesion: 0.53
Nodes (5): apps/yt-dlp/install.au3 (skeleton template, untested), _CreateDesktopShortcut(), _GetYtDlpDir(), _IsYtDlpInstalled(), _WaitForYtDlp()

### Community 30 - "7z Installer"
Cohesion: 0.83
Nodes (3): _Get7ZipDir(), _Is7ZipInstalled(), _WaitFor7Zip()

### Community 31 - "Brave Installer"
Cohesion: 0.83
Nodes (3): _GetBraveDir(), _IsBraveInstalled(), _WaitForBrave()

### Community 32 - "Discord Installer"
Cohesion: 0.83
Nodes (3): _GetDiscordDir(), _IsDiscordInstalled(), _WaitForDiscord()

### Community 33 - "Docker Installer"
Cohesion: 0.83
Nodes (3): _GetDockerDir(), _IsDockerInstalled(), _WaitForDocker()

### Community 34 - "Git Installer"
Cohesion: 0.83
Nodes (3): _GetGitDir(), _IsGitInstalled(), _WaitForGit()

### Community 35 - "GoogleChrome Installer"
Cohesion: 0.83
Nodes (3): _GetChromeExe(), _IsChromeInstalled(), _WaitForChrome()

### Community 36 - "Java Installer"
Cohesion: 0.83
Nodes (3): _GetJavaHome(), _IsJavaInstalled(), _WaitForJava()

### Community 37 - "Kaspersky Installer"
Cohesion: 0.83
Nodes (3): _GetKasperskyExecutable(), _IsKasperskyInstalled(), _WaitForKaspersky()

### Community 38 - "MSYS2 Installer"
Cohesion: 0.83
Nodes (3): _GetMSYS2Dir(), _IsMSYS2Installed(), _WaitForMSYS2()

### Community 39 - "OBS Installer"
Cohesion: 0.83
Nodes (3): _GetOBSExe(), _IsOBSInstalled(), _WaitForOBS()

### Community 45 - "Brave"
Cohesion: 0.67
Nodes (3): Brave, url, version

### Community 46 - "Discord"
Cohesion: 0.67
Nodes (3): Discord, url, version

### Community 47 - "Docker"
Cohesion: 0.67
Nodes (3): Docker, url, version

### Community 48 - "Fonts"
Cohesion: 0.67
Nodes (3): Fonts, url, version

### Community 49 - "Git"
Cohesion: 0.67
Nodes (3): Git, url, version

### Community 50 - "GoogleChrome"
Cohesion: 0.67
Nodes (3): GoogleChrome, url, version

### Community 51 - "Java"
Cohesion: 0.67
Nodes (3): Java, url, version

### Community 52 - "Kaspersky"
Cohesion: 0.67
Nodes (3): Kaspersky, url, version

### Community 53 - "LibreOffice"
Cohesion: 0.67
Nodes (3): LibreOffice, url, version

### Community 54 - "MicrosoftOffice"
Cohesion: 0.67
Nodes (3): MicrosoftOffice, url, version

### Community 55 - "MPC-HC"
Cohesion: 0.67
Nodes (3): MPC-HC, url, version

### Community 56 - "MSYS2"
Cohesion: 0.67
Nodes (3): MSYS2, url, version

### Community 57 - "Notepad++"
Cohesion: 0.67
Nodes (3): Notepad++, url, version

### Community 58 - "OBS"
Cohesion: 0.67
Nodes (3): OBS, url, version

### Community 59 - "PotPlayer"
Cohesion: 0.67
Nodes (3): PotPlayer, url, version

### Community 60 - "Python"
Cohesion: 0.67
Nodes (3): Python, url, version

### Community 61 - "qBittorrent"
Cohesion: 0.67
Nodes (3): qBittorrent, url, version

### Community 62 - "Shell"
Cohesion: 0.67
Nodes (3): Shell, url, version

### Community 63 - "Tailscale"
Cohesion: 0.67
Nodes (3): Tailscale, url, version

### Community 64 - "TeamViewer"
Cohesion: 0.67
Nodes (3): TeamViewer, url, version

### Community 65 - "UltraViewer"
Cohesion: 0.67
Nodes (3): UltraViewer, url, version

### Community 66 - "Unikey"
Cohesion: 0.67
Nodes (3): Unikey, url, version

### Community 67 - "VisualStudio"
Cohesion: 0.67
Nodes (3): VisualStudio, url, version

### Community 68 - "VLC"
Cohesion: 0.67
Nodes (3): VLC, url, version

### Community 69 - "VSCode"
Cohesion: 0.67
Nodes (3): VSCode, url, version

### Community 70 - "WinRAR"
Cohesion: 0.67
Nodes (3): WinRAR, url, version

### Community 71 - "WireGuard"
Cohesion: 0.67
Nodes (3): WireGuard, url, version

### Community 72 - "yt-dlp"
Cohesion: 0.67
Nodes (3): yt-dlp, url, version

### Community 73 - "Zalo"
Cohesion: 0.67
Nodes (3): Zalo, url, version

### Community 74 - "Windows desktop wallpaper configuration"
Cohesion: 0.67
Nodes (3): Windows desktop wallpaper configuration, Windows 11 style wallpaper (dark blue abstract ribbons), Abstract translucent ribbon/fabric forms on dark teal-navy gradient

### Community 75 - "docs/README.md (empty)"
Cohesion: 0.67
Nodes (3): docs/README.md (empty), docs/tree/repository.md (empty), docs/tree/usb.md (empty)

## Ambiguous Edges - Review These
- `apps/run.au3` → `run.au3 (empty)`  [AMBIGUOUS]
  run.au3 · relation: calls

## Knowledge Gaps
- **98 isolated node(s):** `Colors`, `Colors`, `Office Deployment Tool /configure full_en.xml`, `Mini-Installer Interface Standard (params: setup, shortcut, clean, log)`, `Recommended Applications for Future Expansion` (+93 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 197 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **22 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **What is the exact relationship between `apps/run.au3` and `run.au3 (empty)`?**
  _Edge tagged AMBIGUOUS (relation: calls) - confidence is low._
- **Why does `Mini-installer exit codes` connect `Fonts & LibreOffice Installers` to `Discord Installer`, `Docker Installer`, `Git Installer`, `GoogleChrome Installer`, `Java Installer`, `Kaspersky Installer`, `MSYS2 Installer`, `Office Installer`, `OBS Installer`, `Apps Subsystem Docs`, `Apps Runner`, `MPC-HC Installer`, `7z Installer`, `Brave Installer`?**
  _High betweenness centrality (0.108) - this node is a cross-community bridge._
- **Why does `downloadGetAppSetupPath()` connect `App Downloader` to `Apps Runner`?**
  _High betweenness centrality (0.090) - this node is a cross-community bridge._
- **Why does `_BuildTargetQueue()` connect `Apps Runner` to `App Downloader`?**
  _High betweenness centrality (0.090) - this node is a cross-community bridge._
- **What connects `Colors`, `Colors`, `Office Deployment Tool /configure full_en.xml` to the rest of the system?**
  _98 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `GUI Core & App Shell` be split into smaller, more focused modules?**
  _Cohesion score 0.07645875251509054 - nodes in this community are weakly interconnected._
- **Should `Data Module & CSV` be split into smaller, more focused modules?**
  _Cohesion score 0.10621468926553672 - nodes in this community are weakly interconnected._