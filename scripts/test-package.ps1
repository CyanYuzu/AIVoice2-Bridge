param(
 [string]$OriginalPlugin,
 [string]$Version='0.2.0',
 [string]$EditorRoot='C:\Program Files\AI\AIVoice2\AIVoice2Editor'
)
$ErrorActionPreference='Stop'
$projectRoot=Split-Path $PSScriptRoot -Parent
$run=Join-Path $projectRoot ('build\release-validation\package-'+[guid]::NewGuid().ToString('N'))
$package=Join-Path $run 'package'
$editor=Join-Path $run 'editor'
New-Item -ItemType Directory -Path $package,$editor -Force|Out-Null
$archive=Join-Path $projectRoot "dist\releases\$Version\AIVoice2-Bridge-$Version-win-x64.zip"
Expand-Archive -LiteralPath $archive -DestinationPath $package
$allowed=@('API.md','COLLECT-DIAGNOSTICS.ps1','INSTALL.ps1','LICENSE','LICENSE.nlohmann-json.txt','README.md','SHA256.txt','release.json','window_size_plugin.dll')
$actual=@(Get-ChildItem -LiteralPath $package -File|Select-Object -ExpandProperty Name|Sort-Object)
if(Compare-Object ($allowed|Sort-Object) $actual){throw 'Unexpected archive contents'}
$release=Get-Content -LiteralPath (Join-Path $package 'release.json') -Raw|ConvertFrom-Json
$expected=(Get-Content -LiteralPath (Join-Path $package 'SHA256.txt') -Raw).Trim().Split(' ')[0]
$payloadHash=(Get-FileHash -LiteralPath (Join-Path $package 'window_size_plugin.dll') -Algorithm SHA256).Hash.ToLowerInvariant()
if($payloadHash -cne $expected){throw 'Packaged bridge payload does not match SHA256.txt'}
if($release.version -ne $Version -or $release.protocol -ne 2 -or $release.platform -ne 'Windows x64' -or $release.editor_version_check -ne $false -or $release.dll_sha256 -notmatch '^[a-f0-9]{64}$' -or $release.source_commit -notmatch '^[a-f0-9]{40}$'){throw 'Invalid release metadata'}
if($release.dll_sha256 -cne $payloadHash){throw 'release.json payload hash does not match the packaged DLL'}
$originalRoot=(Resolve-Path -LiteralPath $EditorRoot).Path
if(!$OriginalPlugin){
 $candidates=@((Join-Path $originalRoot 'aivoice2_window_size_original.dll'),(Join-Path $originalRoot 'window_size_plugin.dll'))
 foreach($candidate in $candidates){
  if(!(Test-Path -LiteralPath $candidate -PathType Leaf)){continue}
  $bytes=[IO.File]::ReadAllBytes($candidate)
  $ascii=[Text.Encoding]::ASCII.GetString($bytes)
  if(!$ascii.Contains('AIVoice2Bridge_GetProtocolVersion')){$OriginalPlugin=$candidate;break}
 }
}
if(!$OriginalPlugin){throw 'No factory window_size_plugin.dll fixture was found. Pass -OriginalPlugin.'}
$OriginalPlugin=(Resolve-Path -LiteralPath $OriginalPlugin).Path
$originalBytes=[IO.File]::ReadAllBytes($OriginalPlugin)
if([Text.Encoding]::ASCII.GetString($originalBytes).Contains('AIVoice2Bridge_GetProtocolVersion')){throw 'OriginalPlugin must not be a bridge DLL.'}
$originalHash=(Get-FileHash -LiteralPath $OriginalPlugin -Algorithm SHA256).Hash.ToLowerInvariant()
$target=Join-Path $editor 'window_size_plugin.dll'
$backup=Join-Path $editor 'aivoice2_window_size_original.dll'
Copy-Item -LiteralPath $OriginalPlugin -Destination $target
$checks=[Collections.Generic.List[object]]::new()
function Check($Name,$Passed){if(!$Passed){throw $Name};$checks.Add(@{name=$Name;passed=$true});Write-Output "PASS $Name"}
function Run-Installer([switch]$Uninstall){
 $start=[Diagnostics.ProcessStartInfo]::new()
 $start.FileName='powershell.exe'
 $start.Arguments='-NoProfile -ExecutionPolicy Bypass -File "'+(Join-Path $package 'INSTALL.ps1')+'" -EditorRoot "'+$editor+'"'
 if($Uninstall){$start.Arguments+=' -Uninstall'}
 $start.UseShellExecute=$false;$start.CreateNoWindow=$true;$start.RedirectStandardOutput=$true;$start.RedirectStandardError=$true
 $start.EnvironmentVariables['PSModulePath']=(Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\Modules')+';'+(Join-Path $env:ProgramFiles 'WindowsPowerShell\Modules')
 $process=[Diagnostics.Process]::Start($start)
 try{
  if(!$process.WaitForExit(30000)){$process.Kill();throw 'Package fixture installer timed out'}
  $stdout=$process.StandardOutput.ReadToEnd();$stderr=$process.StandardError.ReadToEnd()
  [IO.File]::WriteAllText((Join-Path $run 'stdout.txt'),$stdout)
  [IO.File]::WriteAllText((Join-Path $run 'stderr.txt'),$stderr)
  if($process.ExitCode -ne 0){throw ('Installer exit '+$process.ExitCode+': '+$stderr)}
  return (Get-Content -LiteralPath (Join-Path $package 'installation-result.json') -Raw|ConvertFrom-Json)
 }finally{$process.Dispose()}
}
Check 'archive contains only the distributable payload and docs' ($actual.Count -eq $allowed.Count)
Check 'archive license matches the project license' ((Get-FileHash -LiteralPath (Join-Path $package 'LICENSE')).Hash -eq (Get-FileHash -LiteralPath (Join-Path $projectRoot 'LICENSE')).Hash)
Check 'archive README matches the current installation guide' ((Get-FileHash -LiteralPath (Join-Path $package 'README.md')).Hash -eq (Get-FileHash -LiteralPath (Join-Path $projectRoot 'docs\INSTALLATION.md')).Hash)
Check 'archive API documentation matches the current source' ((Get-FileHash -LiteralPath (Join-Path $package 'API.md')).Hash -eq (Get-FileHash -LiteralPath (Join-Path $projectRoot 'drop-in\README.md')).Hash)
Check 'archive uses a version-independent installer' ((Get-Content -LiteralPath (Join-Path $package 'INSTALL.ps1') -Raw).Contains('Test-BridgeDll'))
Check 'release metadata marks editor version checks disabled' ($release.editor_version_check -eq $false)
$installed=Run-Installer
Check 'fresh install succeeds' ($installed.ok -and $installed.action -eq 'installed')
Check 'fresh install matches released payload' ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash.ToLowerInvariant() -eq $payloadHash)
Check 'fresh install preserves the factory plugin' ((Get-FileHash -LiteralPath $backup -Algorithm SHA256).Hash.ToLowerInvariant() -eq $originalHash)
$repeat=Run-Installer
Check 'repeat installation succeeds' ($repeat.ok -and (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash.ToLowerInvariant() -eq $payloadHash)
$restored=Run-Installer -Uninstall
Check 'uninstall restores the factory plugin' ($restored.action -eq 'restored' -and (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash.ToLowerInvariant() -eq $originalHash)
$summary=@{checks=$checks;dll_sha256=$expected;archive_entries=$actual;release=$release;original_plugin_sha256=$originalHash;production_directory_modified=$false;installer_host='Windows PowerShell 5.1'}
$evidence=Join-Path $projectRoot 'evidence'
New-Item -ItemType Directory -Path $evidence -Force|Out-Null
$summary|ConvertTo-Json -Depth 6|Set-Content -LiteralPath (Join-Path $evidence 'release-package.json') -Encoding utf8