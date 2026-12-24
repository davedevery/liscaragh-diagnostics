# Windows patching diagnostics

Four small, read-only PowerShell scripts for the checks described in the Liscaragh Field Notes guides on Defender findings and Windows Update. They change nothing on the PC: no registry writes, no file changes, no service changes, no network calls. The two search scripts skip cloud placeholder files such as OneDrive's, because reading them would download them.

| Script | What it does | Guide |
| --- | --- | --- |
| `Find-OpenSslCopies.ps1` | Lists every `libcrypto` and `libssl` DLL with path, file version and owning company, so you can match the path Defender reports to the application that carries it | https://liscaragh.com/notes/defender-still-flags-openssl-after-patch/ |
| `Find-Log4jCopies.ps1` | Lists `log4j-core` JARs; with `-ScanArchives` also finds `JndiLookup.class` inside JAR, WAR and EAR files | https://liscaragh.com/notes/java-log4j-copies-inside-applications/ |
| `Get-PendingRestartIndicators.ps1` | Shows the usual pending-restart indicators and what each one means | https://liscaragh.com/notes/restart-pending-forever-windows/ |
| `Get-WindowsUpdateBasics.ps1` | Returns the WinHTTP proxy setting, update-related service states and free space on the system drive. It tests no connection | https://liscaragh.com/notes/windows-update-stuck-at-percentage/ |

## Use

Run in Windows PowerShell 5.1 or PowerShell 7. Dates in the output are text in ISO format, so they look the same in both. The search scripts look in both Program Files folders and ProgramData by default. Pass `-Path` to choose other folders, or `-Path "$env:SystemDrive\"` for the whole drive, which is heavy on a PC in use. They report how many folders they could not read, so run elevated for a whole result. A search of the default folders takes from one to a few minutes, and `-ScanArchives` much longer; a progress bar shows it is working.

    .\scripts\Find-OpenSslCopies.ps1 | Sort-Object Path | Format-Table -AutoSize

## What these scripts will not do

They do not tell you whether a finding is fixed, and they do not update anything. A file version is evidence about one file. Defender reports what it last saw, so compare the path and version here with the finding, then update the owning application through its vendor. Do not overwrite a DLL or edit a JAR by hand.

The Log4j search by filename misses copies nested in other archives. `-ScanArchives` opens .jar, .war and .ear files, but not archives inside archives, so it is not a complete inventory. `Get-PendingRestartIndicators.ps1 -ShowRenameEntries` can show user names and paths, so check the output before posting it publicly.

## Disclosure

Published by Liscaragh Software, which makes Liscaragh Assure and Liscaragh Migrate. These scripts are separate from those products and need neither.

## Licence

MIT. See LICENSE.
