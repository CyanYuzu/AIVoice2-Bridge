$ErrorActionPreference='Stop'
$projectRoot=Split-Path $PSScriptRoot -Parent
$run=Join-Path $projectRoot ('build\installer-tests\'+[guid]::NewGuid().ToString('N'))
$package=Join-Path $run 'package'
New-Item -ItemType Directory -Path $package -Force|Out-Null
Copy-Item -LiteralPath (Join-Path $projectRoot 'drop-in\INSTALL.ps1') -Destination (Join-Path $package 'INSTALL.ps1')
function Write-TextFile([string]$Path,[string]$Contents){
 [IO.File]::WriteAllText($Path,$Contents,[Text.UTF8Encoding]::new($false))
}
function Put-File([string]$Path,[string]$Contents){
 Write-TextFile $Path $Contents
 return (Get-FileHash -LiteralPath $Path).Hash.ToLowerInvariant()
}
$payloadText='fixture current bridge AIVoice2Bridge_GetProtocolVersion'
$payloadHash=Put-File (Join-Path $package 'window_size_plugin.dll') $payloadText
Set-Content -LiteralPath (Join-Path $package 'SHA256.txt') -Value ($payloadHash+'  window_size_plugin.dll') -Encoding ascii
$checks=[Collections.Generic.List[object]]::new()
function Check([string]$Name,[bool]$Passed){
 if(!$Passed){throw "FAILED: $Name"}
 $checks.Add(@{name=$Name;passed=$true})
 Write-Output "PASS $Name"
}
function New-Editor([string]$Name,[string]$Target,[string]$Backup=$null,[switch]$NoTarget){
 $root=Join-Path $run $Name
 New-Item -ItemType Directory -Path $root -Force|Out-Null
 if(!$NoTarget){Write-TextFile (Join-Path $root 'window_size_plugin.dll') $Target}
 if($Backup -ne ''){Write-TextFile (Join-Path $root 'aivoice2_window_size_original.dll') $Backup}
 return $root
}
function Snapshot([string]$Root){
 $files=@(Get-ChildItem -LiteralPath $Root -Recurse -File|Sort-Object FullName|ForEach-Object {
  $_.FullName.Substring($Root.Length)+'='+(Get-FileHash -LiteralPath $_.FullName).Hash
 })
 return ($files -join [Environment]::NewLine)
}
function Invoke-Installer([string]$Root,[switch]$Uninstall){
 $start=[Diagnostics.ProcessStartInfo]::new()
 $start.FileName='powershell.exe'
 $start.Arguments='-NoProfile -ExecutionPolicy Bypass -File "'+(Join-Path $package 'INSTALL.ps1')+'" -EditorRoot "'+$Root+'"'
 if($Uninstall){$start.Arguments+=' -Uninstall'}
 $start.UseShellExecute=$false;$start.CreateNoWindow=$true;$start.RedirectStandardOutput=$true;$start.RedirectStandardError=$true
 $start.EnvironmentVariables['PSModulePath']=(Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\Modules')+';'+(Join-Path $env:ProgramFiles 'WindowsPowerShell\Modules')
 $process=[Diagnostics.Process]::Start($start)
 try{
  if(!$process.WaitForExit(15000)){$process.Kill();throw 'Installer fixture timed out'}
  $stdout=$process.StandardOutput.ReadToEnd();$stderr=$process.StandardError.ReadToEnd()
  $report=Get-Content -LiteralPath (Join-Path $package 'installation-result.json') -Raw|ConvertFrom-Json
  return [pscustomobject]@{ExitCode=$process.ExitCode;Report=$report;StdOut=$stdout;StdErr=$stderr}
 }finally{$process.Dispose()}
}
function Expect-Reject([string]$Name,[string]$Root,[string]$Code,[switch]$Uninstall){
 $before=Snapshot $Root
 $result=Invoke-Installer $Root -Uninstall:$Uninstall
 Check ($Name+' exits with code 1') ($result.ExitCode -eq 1)
 Check ($Name+' reports '+$Code) (!$result.Report.ok -and $result.Report.code -eq $Code)
 Check ($Name+' changes no files') ($before -ceq (Snapshot $Root))
}

$fresh=New-Editor 'fresh' 'factory plugin A'
$result=Invoke-Installer $fresh
Check 'fresh install succeeds on a single plugin fixture' ($result.ExitCode -eq 0 -and $result.Report.ok -and $result.Report.action -eq 'installed')
Check 'fresh install writes the packaged bridge' ((Get-FileHash -LiteralPath (Join-Path $fresh 'window_size_plugin.dll')).Hash.ToLowerInvariant() -eq $payloadHash)
Check 'fresh install preserves the factory plugin' ((Get-Content -LiteralPath (Join-Path $fresh 'aivoice2_window_size_original.dll') -Raw) -ceq 'factory plugin A')
$result=Invoke-Installer $fresh
Check 'repeat install is idempotent' ($result.ExitCode -eq 0 -and $result.Report.action -eq 'installed' -and @(Get-ChildItem -LiteralPath $fresh -Filter '*.bak').Count -eq 0)
Check 'repeat install leaves the factory backup unchanged' ((Get-Content -LiteralPath (Join-Path $fresh 'aivoice2_window_size_original.dll') -Raw) -ceq 'factory plugin A')
$result=Invoke-Installer $fresh -Uninstall
Check 'uninstall restores the factory plugin' ($result.ExitCode -eq 0 -and $result.Report.action -eq 'restored' -and (Get-Content -LiteralPath (Join-Path $fresh 'window_size_plugin.dll') -Raw) -ceq 'factory plugin A')
$before=Snapshot $fresh
$result=Invoke-Installer $fresh -Uninstall
Check 'uninstall is a no-op when the target is already a non-bridge plugin' ($result.ExitCode -eq 0 -and $result.Report.action -eq 'already-original' -and $before -ceq (Snapshot $fresh))

$noBackup=New-Editor 'bridge-no-backup' $payloadText
Expect-Reject 'bridge without backup cannot install' $noBackup 'BACKUP_MISSING'
Expect-Reject 'bridge without backup cannot uninstall' $noBackup 'BACKUP_MISSING' -Uninstall

$upgrade=New-Editor 'editor-updated' 'factory plugin B' 'factory plugin A'
$result=Invoke-Installer $upgrade
Check 'installer handles a new editor factory plugin over a stale backup' ($result.ExitCode -eq 0 -and $result.Report.action -eq 'installed')
Check 'installer updates the live backup to the current factory plugin' ((Get-Content -LiteralPath (Join-Path $upgrade 'aivoice2_window_size_original.dll') -Raw) -ceq 'factory plugin B')
Check 'installer archives the old factory backup separately' ($result.Report.archived_backup -and (Get-Content -LiteralPath $result.Report.archived_backup -Raw) -ceq 'factory plugin A')
$result=Invoke-Installer $upgrade
Check 'repeating an editor-update install does not create another archive' ($result.ExitCode -eq 0 -and !$result.Report.archived_backup -and @(Get-ChildItem -LiteralPath $upgrade -Filter '*.bak').Count -eq 1)
$result=Invoke-Installer $upgrade -Uninstall
Check 'uninstall after an editor update restores the new factory plugin' ($result.ExitCode -eq 0 -and (Get-Content -LiteralPath (Join-Path $upgrade 'window_size_plugin.dll') -Raw) -ceq 'factory plugin B')

$legacy=New-Editor 'legacy-bridge' 'fixture legacy bridge AIVoice2Bridge_GetProtocolVersion' 'factory plugin A'
$result=Invoke-Installer $legacy
Check 'a bridge target is recognized without a version allowlist' ($result.ExitCode -eq 0 -and $result.Report.action -eq 'installed')
Check 'a bridge target never overwrites the factory backup' ((Get-Content -LiteralPath (Join-Path $legacy 'aivoice2_window_size_original.dll') -Raw) -ceq 'factory plugin A')
Check 'bridge upgrade retains the factory backup' (@(Get-ChildItem -LiteralPath $legacy -Filter '*.bak').Count -eq 0)

$foreign=New-Editor 'foreign-replacement' 'third-party plugin' 'factory plugin A'
$result=Invoke-Installer $foreign
Check 'non-bridge plugin is treated as the current factory plugin' ($result.ExitCode -eq 0 -and $result.Report.action -eq 'installed')
Check 'non-bridge replacement is preserved as the live backup' ((Get-Content -LiteralPath (Join-Path $foreign 'aivoice2_window_size_original.dll') -Raw) -ceq 'third-party plugin')
Check 'previous factory backup is archived' ($result.Report.archived_backup -and (Get-Content -LiteralPath $result.Report.archived_backup -Raw) -ceq 'factory plugin A')

$alreadyOriginal=New-Editor 'already-original' 'new factory plugin' 'old factory plugin'
$before=Snapshot $alreadyOriginal
$result=Invoke-Installer $alreadyOriginal -Uninstall
Check 'uninstall does not overwrite a new factory plugin with a stale backup' ($result.ExitCode -eq 0 -and $result.Report.action -eq 'already-original' -and $before -ceq (Snapshot $alreadyOriginal))

$missing=New-Editor 'missing-target' '' -NoTarget
Expect-Reject 'missing editor plugin is rejected before writing' $missing 'TARGET_MISSING'

$originalPayload=Get-Content -LiteralPath (Join-Path $package 'window_size_plugin.dll') -Raw
Write-TextFile (Join-Path $package 'window_size_plugin.dll') 'tampered bridge'
$hashCase=New-Editor 'tampered-payload' 'factory plugin A'
Expect-Reject 'tampered payload is rejected before writing' $hashCase 'BRIDGE_PAYLOAD_MISMATCH'
Write-TextFile (Join-Path $package 'window_size_plugin.dll') $originalPayload
$result=Invoke-Installer $hashCase
Check 'restored package payload installs after the tamper check' ($result.ExitCode -eq 0 -and $result.Report.sha256 -eq $payloadHash)

$summary=@{checks=$checks;fixture_only=$true;production_installation_modified=$false;installer_host='Windows PowerShell 5.1'}
New-Item -ItemType Directory -Path (Join-Path $projectRoot 'evidence') -Force|Out-Null
$summary|ConvertTo-Json -Depth 6|Set-Content -LiteralPath (Join-Path $projectRoot 'evidence\installer-tests.json') -Encoding utf8
Write-Output "All $($checks.Count) installer checks passed."