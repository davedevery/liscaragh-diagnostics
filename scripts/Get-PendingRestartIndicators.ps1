<#
.SYNOPSIS
  Returns the usual indicators that Windows thinks a restart is pending, one object per indicator.
.DESCRIPTION
  READ ONLY. Changes nothing. Do not delete these keys to make a message go away: that can hide work Windows still has to finish.
  Works in Windows PowerShell 5.1 and PowerShell 7. Run elevated for the fullest result.

  Meaning of each indicator:
  - CBS RebootPending: servicing has staged changes that need a restart. This is the one that matters for Windows updates.
  - CBS PackagesPending: community practice, not covered by Microsoft guidance. A package may be half-applied.
  - Windows Update RebootRequired: the update client wants a restart after installing.
  - PendingFileRenameOperations: files to move or delete at next boot. Installers and security software often write this, so it gives false positives.
.PARAMETER ShowRenameEntries
  Also return the entries in PendingFileRenameOperations. They can contain user names and folder paths, so check them before posting them anywhere public.
#>
[CmdletBinding()]
param([switch]$ShowRenameEntries)
$cbs = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing'
$wu  = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update'
$sm  = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager'
$rename = @((Get-ItemProperty -Path $sm -ErrorAction SilentlyContinue).PendingFileRenameOperations | Where-Object { $_ })
$ti = Get-Service -Name TrustedInstaller -ErrorAction SilentlyContinue
$boot = (Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue).LastBootUpTime
[pscustomobject]@{ Indicator = 'CBS RebootPending'; Present = (Test-Path "$cbs\RebootPending") }
[pscustomobject]@{ Indicator = 'CBS PackagesPending'; Present = (Test-Path "$cbs\PackagesPending") }
[pscustomobject]@{ Indicator = 'Windows Update RebootRequired'; Present = (Test-Path "$wu\RebootRequired") }
[pscustomobject]@{ Indicator = 'PendingFileRenameOperations'; Present = ($rename.Count -gt 0) }
if ($ShowRenameEntries) { foreach ($e in $rename) { [pscustomobject]@{ Indicator = 'PendingFileRenameOperations entry'; Present = $e } } }
if ($ti) { Write-Host ("TrustedInstaller service: {0}, start type {1}. Microsoft describes it as normally Manual, changing itself to Automatic to finish a transaction." -f $ti.Status, $ti.StartType) }
if ($boot) { Write-Host ("Last boot: {0}. If it was a shutdown with Fast Startup on, choose Restart instead." -f $boot) }
