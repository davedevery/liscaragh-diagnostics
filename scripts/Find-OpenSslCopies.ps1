<#
.SYNOPSIS
  Lists OpenSSL library files on a PC with path, file version and owning company.
.DESCRIPTION
  READ ONLY. Changes nothing on the PC. Windows has no single system copy of OpenSSL, so applications can carry their own.
  Use the output to match the path Defender reports to the application that owns it, then update that application through its vendor.
  Looks for libcrypto*.dll and libssl*.dll, and for the older names libeay32.dll and ssleay32.dll.

  What it skips, and says so at the end:
  - Folders it was not allowed to read. "Nothing found" can mean "not allowed to look", so run elevated for a whole result.
  - Reparse points (junctions and symbolic links), so the search cannot loop or leave the folder.
  - Cloud placeholder files (OneDrive and similar, attributes Offline, RecallOnOpen, RecallOnDataAccess), because reading them would download them.

  A full search takes minutes on a PC with many files (about a minute and a half for the default folders on one test PC; times vary with the PC), and shows progress while it runs.
  Works in Windows PowerShell 5.1 and PowerShell 7.
.PARAMETER Path
  Folders to search. Default: both Program Files folders and ProgramData. To search the whole drive pass -Path "$env:SystemDrive\"; that is heavy on a PC in use.
.EXAMPLE
  .\Find-OpenSslCopies.ps1 | Sort-Object Path
#>
[CmdletBinding()]
param([string[]]$Path = @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData))
$names = 'libcrypto*.dll', 'libssl*.dll', 'libeay32.dll', 'ssleay32.dll'
$reparse = 0x400; $directory = 0x10; $cloud = 0x1000 -bor 0x40000 -bor 0x400000
$unreadable = 0; $skippedCloud = 0; $seen = 0
foreach ($root in ($Path | Where-Object { $_ -and (Test-Path -LiteralPath $_) })) {
  $stack = New-Object System.Collections.Generic.Stack[string]; $stack.Push($root)
  while ($stack.Count -gt 0) {
    $dir = $stack.Pop(); $seen++
    if (($seen % 200) -eq 0) { Write-Progress -Activity 'Searching for OpenSSL files' -Status $dir }
    try { $entries = [System.IO.DirectoryInfo]::new($dir).EnumerateFileSystemInfos() } catch { $unreadable++; continue }
    try {
      foreach ($i in $entries) {
        $attr = [int]$i.Attributes
        if ($attr -band $reparse) { continue }
        if ($attr -band $directory) { $stack.Push($i.FullName); continue }
        $hit = $false; foreach ($n in $names) { if ($i.Name -like $n) { $hit = $true; break } }
        if (-not $hit) { continue }
        if ($attr -band $cloud) { $skippedCloud++; continue }
        $v = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($i.FullName)
        [pscustomobject]@{ Path = $i.FullName; FileVersion = $v.FileVersion; Product = $v.ProductName; Company = $v.CompanyName; Modified = $i.LastWriteTime.ToString('o') }
      }
    } catch { $unreadable++ }
  }
}
Write-Progress -Activity 'Searching for OpenSSL files' -Completed
Write-Host ("Folders that could not be read: {0}. Cloud placeholder files skipped: {1}. Run elevated for a whole result." -f $unreadable, $skippedCloud)
