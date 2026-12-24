<#
.SYNOPSIS
  Lists log4j-core JAR files and, optionally, finds JndiLookup.class inside JAR, WAR and EAR archives.
.DESCRIPTION
  READ ONLY. Changes nothing on the PC. A patched Java runtime does not change the copy of Log4j that an application carries.
  Use the path to identify the application, then ask its vendor for a fixed build. Never edit a vendor's JAR.

  A filename search misses copies nested in other archives. -ScanArchives opens each .jar, .war and .ear file as a zip and looks for
  JndiLookup.class. Archives inside archives are not opened, so it is still not a complete inventory.

  What it skips, and says so at the end:
  - Folders it was not allowed to read. "Nothing found" can mean "not allowed to look", so run elevated for a whole result.
  - Reparse points (junctions and symbolic links), so the search cannot loop or leave the folder.
  - Cloud placeholder files (OneDrive and similar), because reading or opening them would download them.

  A full search takes minutes, and with -ScanArchives it can take much longer, because every archive is opened. Progress is shown while it runs.
  Works in Windows PowerShell 5.1 and PowerShell 7.
.PARAMETER Path
  Folders to search. Default: both Program Files folders and ProgramData. To search the whole drive pass -Path "$env:SystemDrive\"; that is heavy on a PC in use.
.PARAMETER ScanArchives
  Also open every .jar, .war and .ear file under Path. Much slower.
#>
[CmdletBinding()]
param([string[]]$Path = @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData), [switch]$ScanArchives)
Add-Type -AssemblyName System.IO.Compression.FileSystem
$reparse = 0x400; $directory = 0x10; $cloud = 0x1000 -bor 0x40000 -bor 0x400000
$archiveExt = '.jar', '.war', '.ear'
$unreadable = 0; $skippedCloud = 0; $unopened = 0; $seen = 0
foreach ($root in ($Path | Where-Object { $_ -and (Test-Path -LiteralPath $_) })) {
  $stack = New-Object System.Collections.Generic.Stack[string]; $stack.Push($root)
  while ($stack.Count -gt 0) {
    $dir = $stack.Pop(); $seen++
    if (($seen % 200) -eq 0) { Write-Progress -Activity 'Searching for Log4j files' -Status $dir }
    try { $entries = [System.IO.DirectoryInfo]::new($dir).EnumerateFileSystemInfos() } catch { $unreadable++; continue }
    try {
      foreach ($i in $entries) {
        $attr = [int]$i.Attributes
        if ($attr -band $reparse) { continue }
        if ($attr -band $directory) { $stack.Push($i.FullName); continue }
        $ext = $i.Extension.ToLowerInvariant()
        $isArchive = ($ext -eq '.jar') -or ($ext -eq '.war') -or ($ext -eq '.ear')
        $isLog4j = ($i.Name -like 'log4j-core*.jar')
        if (-not $isLog4j -and -not ($ScanArchives -and $isArchive)) { continue }
        if ($attr -band $cloud) { $skippedCloud++; continue }
        if ($isLog4j) { [pscustomobject]@{ Kind = 'log4j-core file'; Path = $i.FullName; Detail = $i.Name } }
        if ($ScanArchives -and $isArchive) {
          $z = $null
          try {
            $z = [IO.Compression.ZipFile]::OpenRead($i.FullName)
            $hit = $z.Entries | Where-Object { $_.FullName -like '*JndiLookup.class' } | Select-Object -First 1
            if ($hit) { [pscustomobject]@{ Kind = 'JndiLookup.class inside archive'; Path = $i.FullName; Detail = $hit.FullName } }
          } catch { $unopened++ } finally { if ($z) { $z.Dispose() } }
        }
      }
    } catch { $unreadable++ }
  }
}
Write-Progress -Activity 'Searching for Log4j files' -Completed
Write-Host ("Folders that could not be read: {0}. Cloud placeholder files skipped: {1}. Archives that could not be opened: {2}. Run elevated for a whole result." -f $unreadable, $skippedCloud, $unopened)
