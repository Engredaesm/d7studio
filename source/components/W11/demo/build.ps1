<#
  Builds the gallery of the Windows 11 components, W11Demo.exe.

  With Delphi 7 (the default): bin\W11Demo.exe, by the installed Delphi 7's dcc32, which must hold the modernized
  RTL/VCL (D7 Studio's Setup, or the patch's patch.ps1). The program is built with the run-time packages rtl and vcl,
  which Windows finds in Delphi 7's Bin through the PATH.

  With RAD Studio (-RadStudio): bin\RAD\<platform>\W11Demo.exe, by RAD Studio's dcc32 (Win32) or dcc64 (Win64), linked
  without run-time packages, its manifest W11DemoManifest.rc compiled by RAD Studio's brcc32 first. The newest RAD
  Studio installed is taken whose library path holds the components' units (DXTools' setup puts them there), else the
  newest one. The two units of the modernized RTL/VCL the components use that RAD Studio lacks - DwmApi and
  ShellScaling - are taken from beside the components' units, else from the patched Delphi 7's Source. The demo is
  compiled from a copy in bin\RAD\<platform>\src: every dcc reads the .cfg beside a project, and the one Delphi 7
  writes names Delphi 7's Lib.

  The components come from their sources in .. (the folder above this one) when they are there, else from their
  units on the IDE's library path: where D7 Studio's Setup (Delphi 7's Components\W11) or DXTools' setup installed them.
  -Units names the folder of the units instead (built by the same compiler).

  Usage:  .\build.ps1 [-Units <folder>] [-Run]
          .\build.ps1 -RadStudio [-Platform Win32|Win64] [-Units <folder>] [-Run]
#>
param([switch]$RadStudio, [ValidateSet('Win32', 'Win64')][string]$Platform = 'Win32', [string]$Units = '', [switch]$Run)
$ErrorActionPreference = 'Stop'
$sources = Join-Path $PSScriptRoot '..'
# the units' folder given (-Units); the script's own $units is another name for the same variable
$given = if ($Units) { (Resolve-Path $Units).Path } else { '' }
if ($given -and -not (Test-Path (Join-Path $given 'W11Controls.dcu'))) { throw "no W11Controls.dcu in $given" }
$fromSources = -not $given -and (Test-Path (Join-Path $sources 'W11Components.dpk'))

# the folders of a library path (';' between them) with the macros of Macros expanded; those with a macro left out
function Get-PathFolders([string]$Path, [hashtable]$Macros) {
  foreach ($item in ($Path -split ';')) {
    $f = $item.Trim()
    foreach ($m in $Macros.Keys) { $f = $f.Replace("`$($m)", $Macros[$m]) }
    if ($f -and $f -notmatch '\$\(') { $f }
  }
}

# the first folder of Folders that holds the components' units, $null when none does
function Find-UnitFolder([string[]]$Folders) {
  foreach ($f in $Folders) { if (Test-Path (Join-Path $f 'W11Controls.dcu')) { return $f } }
  $null
}

# Delphi 7: RootDir of its key (the user's, else the machine's) with Bin\dcc32.exe
function Get-Delphi7Root {
  foreach ($key in 'HKCU:\Software\Borland\Delphi\7.0', 'HKLM:\SOFTWARE\WOW6432Node\Borland\Delphi\7.0',
                   'HKLM:\SOFTWARE\Borland\Delphi\7.0') {
    $p = Get-ItemProperty $key -ErrorAction SilentlyContinue
    if ($p -and $p.RootDir -and (Test-Path (Join-Path $p.RootDir 'Bin\dcc32.exe'))) { return $p.RootDir.TrimEnd('\') }
  }
  $null
}

if (-not $RadStudio) {
  $root = Get-Delphi7Root
  if (-not $root) { throw 'no Delphi 7 (RootDir of Software\Borland\Delphi\7.0 with Bin\dcc32.exe)' }
  if (-not (Test-Path (Join-Path $root 'Lib\ShellScaling.dcu'))) {
    throw "the modernized RTL/VCL is not installed in $root (its Lib has no ShellScaling.dcu)"
  }
  # the components: their sources beside the demo's folder, else the units on Delphi 7's library path
  if ($given) { $units = $given }
  elseif ($fromSources) { $units = $sources }
  else {
    $path = (Get-ItemProperty 'HKCU:\Software\Borland\Delphi\7.0\Library' -ErrorAction SilentlyContinue).'Search Path'
    $units = Find-UnitFolder (@(Get-PathFolders "$path" @{ DELPHI = $root }) + (Join-Path $root 'Components\W11'))
    if (-not $units) { throw "the Windows 11 components are not installed in Delphi 7 (no W11Controls.dcu on its library path)" }
  }
  $out = Join-Path $PSScriptRoot 'bin'
  New-Item -ItemType Directory -Force (Join-Path $out 'dcu') | Out-Null
  # dcc32 resolves the paths of the .dpr against the current folder
  Push-Location $PSScriptRoot
  try {
    & (Join-Path $root 'Bin\dcc32.exe') -Q -B "-E$out" "-N$out\dcu" '-LUrtl;vcl' "-U$units" -W-UNSAFE_TYPE -W-UNSAFE_CODE -W-UNSAFE_CAST W11Demo.dpr
    if ($LASTEXITCODE -ne 0) { throw "dcc32 failed ($LASTEXITCODE)" }
  } finally {
    Pop-Location
  }
}
else {
  # RAD Studio's installations, newest first: Software\Embarcadero\BDS\<version>, the user's and the machine's
  $rads = @()
  foreach ($key in 'HKCU:\Software\Embarcadero\BDS', 'HKLM:\SOFTWARE\WOW6432Node\Embarcadero\BDS', 'HKLM:\SOFTWARE\Embarcadero\BDS') {
    foreach ($k in Get-ChildItem $key -ErrorAction SilentlyContinue) {
      $ver = $null
      if (-not [version]::TryParse($k.PSChildName, [ref]$ver) -or ($rads | Where-Object { $_.Version -eq $ver })) { continue }
      $rootDir = (Get-ItemProperty $k.PSPath -ErrorAction SilentlyContinue).RootDir
      if (-not $rootDir) { continue }
      $rootDir = $rootDir.TrimEnd('\')
      $dcc = Join-Path $rootDir ('bin\' + $(if ($Platform -eq 'Win32') { 'dcc32.exe' } else { 'dcc64.exe' }))
      if (Test-Path $dcc) { $rads += [pscustomobject]@{ Version = $ver; Name = $k.PSChildName; Root = $rootDir; Dcc = $dcc } }
    }
  }
  if ($rads.Count -eq 0) { throw "no RAD Studio with the $Platform compiler is installed" }
  $rads = @($rads | Sort-Object Version -Descending)
  # the components' units on each one's library path
  $rad = $null; $units = $null
  foreach ($r in $rads) {
    $path = (Get-ItemProperty "HKCU:\Software\Embarcadero\BDS\$($r.Name)\Library\$Platform" -ErrorAction SilentlyContinue).'Search Path'
    $macros = @{ BDS = $r.Root; BDSLIB = (Join-Path $r.Root 'lib'); Platform = $Platform
      BDSCOMMONDIR = (Join-Path ([Environment]::GetFolderPath('CommonDocuments')) "Embarcadero\Studio\$($r.Name)") }
    $found = Find-UnitFolder @(Get-PathFolders "$path" $macros)
    if ($found) { $rad = $r; $units = $found; break }
  }
  if ($given) { $rad = $rads[0]; $units = $given }
  elseif ($fromSources) { $rad = $rads[0]; $units = $sources }
  elseif (-not $units) {
    throw "the Windows 11 components are not installed for RAD Studio's $Platform platform (no W11Controls.dcu on its library path)"
  }
  $out = Join-Path $PSScriptRoot "bin\RAD\$Platform"
  $src = Join-Path $out 'src'
  $modern = Join-Path $out 'modern'
  foreach ($d in $src, $modern) { if (Test-Path $d) { Remove-Item -LiteralPath $d -Recurse -Force } }
  New-Item -ItemType Directory -Force $src, $modern, (Join-Path $out 'dcu') | Out-Null
  foreach ($mask in '*.dpr', '*.pas', '*.dfm', '*.rc', '*.manifest') { Copy-Item (Join-Path $PSScriptRoot $mask) $src }
  # the modernized RTL/VCL's units: beside the components' units, else the patched Delphi 7's
  $d7 = Get-Delphi7Root
  foreach ($f in 'DwmApi.pas', 'ShellScaling.pas') {
    $places = @(Join-Path $units $f)
    if ($d7) { $places += Join-Path $d7 "Source\Rtl\Win\$f" }
    $file = $places | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $file) { throw "no ${f}: neither beside the components' units nor in a patched Delphi 7's Source" }
    Copy-Item $file $modern
  }
  $lib = Join-Path $rad.Root "lib\$($Platform.ToLower())\release"
  Push-Location $src
  try {
    # the manifest's .res, which the .dpr links under UNICODE (RAD Studio's IDE compiles it itself, the command line not)
    & (Join-Path $rad.Root 'bin\brcc32.exe') W11DemoManifest.rc | Out-Null
    if (-not (Test-Path 'W11DemoManifest.res')) { throw 'brcc32 made no W11DemoManifest.res' }
    $log = @(& $rad.Dcc --no-config -Q -B '-NSWinapi;System.Win;System;Vcl;Vcl.Imaging;Vcl.Shell;Data;Xml' "-U$modern;$units;$lib" `
      "-R$lib" "-E$out" "-NU$out\dcu" -W-UNSAFE_TYPE -W-UNSAFE_CODE -W-UNSAFE_CAST -W-SYMBOL_PLATFORM W11Demo.dpr 2>&1 |
      ForEach-Object { "$_" })
    $code = $LASTEXITCODE
  } finally {
    Pop-Location
  }
  $log | Where-Object { $_ -match 'Error|Fatal' }
  # a compiler that refuses the command line (a Community Edition's) exits with 0 and builds nothing
  if ($log -match 'does not support command line compiling') { throw "RAD Studio $($rad.Name) does not compile from the command line" }
  if ($code -ne 0 -or -not (Test-Path (Join-Path $out 'W11Demo.exe'))) { throw "$(Split-Path $rad.Dcc -Leaf) failed ($code)" }
}
"built $(Join-Path $out 'W11Demo.exe')"
if ($Run) { Start-Process (Join-Path $out 'W11Demo.exe') }
