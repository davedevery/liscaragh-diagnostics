<#
.SYNOPSIS
  Returns basic local facts that matter when a Windows Update download sits at 0 percent.
.DESCRIPTION
  READ ONLY. Makes no network calls and changes nothing. It reports the WinHTTP proxy setting (a proxy set for the user but not for WinHTTP
  can break update downloads), the state of the services Microsoft names, and free space on the system drive. It does not test whether the PC can reach Windows Update.
  Works in Windows PowerShell 5.1 and PowerShell 7.
  For the update log, Get-WindowsUpdateLog merges the trace files and writes WindowsUpdate.log to the desktop of the user who runs it.
  Also check %windir%\Logs\CBS\CBS.log.
#>
[CmdletBinding()] param()
$services = foreach ($n in 'wuauserv', 'UsoSvc', 'BITS', 'mpssvc', 'TrustedInstaller') {
  $s = Get-Service -Name $n -ErrorAction SilentlyContinue
  if ($s) { [pscustomobject]@{ Name = $s.Name; DisplayName = $s.DisplayName; Status = [string]$s.Status; StartType = [string]$s.StartType } }
}
$d = Get-PSDrive -Name ($env:SystemDrive.TrimEnd(':'))
[pscustomobject]@{
  WinHttpProxy      = ((netsh winhttp show proxy) -join ' ').Trim()
  SystemDriveFreeGB = [math]::Round($d.Free / 1GB, 1)
  SystemDriveSizeGB = [math]::Round(($d.Free + $d.Used) / 1GB, 1)
  Services          = $services
}
