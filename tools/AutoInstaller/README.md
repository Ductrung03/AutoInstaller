# AUTOINSTALLER DEV TOOLS

```powershell
tools\AutoInstaller\au3check.ps1                           # syntax check of every program (0 problems expected)
tools\AutoInstaller\build.ps1 [-Clean]                      # compile run.exe and apps\<App>\install.exe
python tools/AutoInstaller/i18n_manager.py  audit|sort|sync|fix-fallbacks|scan-hardcoded|clean-unused|coverage
python tools/AutoInstaller/theme_manager.py audit|sort|sync|scan-hardcoded|clean-unused|coverage
python tools/AutoInstaller/data_manager.py  audit|sort|stats
```

Translation keys used as `i18nGet("prefix." & $var, ...)` are recognised as a prefix, so `clean-unused` keeps every key under that prefix.
