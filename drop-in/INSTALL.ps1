param([string]$EditorRoot='C:\Program Files\AI\AIVoice2\AIVoice2Editor',[switch]$Uninstall)
$ErrorActionPreference='Stop'
$log=Join-Path $PSScriptRoot 'installation-result.json'
$pluginFile='window_size_plugin.dll'
$originalFile='aivoice2_window_size_original.dll'
$archivedBackup=$null
$action='none'
function Reject([string]$Code,[string]$Message){
 $exception=[InvalidOperationException]::new($Message)
 $exception.Data['code']=$Code
 throw $exception
}
function Get-Digest([string]$Path){
 return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Test-BridgeDll([string]$Path){
 if(!(Test-Path -LiteralPath $Path -PathType Leaf)){return $false}
 try{
  $ascii=[Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($Path))
  return $ascii.Contains('AIVoice2Bridge_GetProtocolVersion')
 }catch{return $false}
}
try{
 $EditorRoot=(Resolve-Path -LiteralPath $EditorRoot).Path
 $target=Join-Path $EditorRoot $pluginFile
 $backup=Join-Path $EditorRoot $originalFile
 $payload=Join-Path $PSScriptRoot $pluginFile
 $payloadHashFile=Join-Path $PSScriptRoot 'SHA256.txt'
 if(!(Test-Path -LiteralPath $payloadHashFile -PathType Leaf)){Reject 'PACKAGE_INVALID' 'SHA256.txt is missing from the package.'}
 if(!(Test-Path -LiteralPath $payload -PathType Leaf)){Reject 'PACKAGE_INVALID' 'window_size_plugin.dll is missing from the package.'}
 $expected=(Get-Content -LiteralPath $payloadHashFile -Raw).Trim().Split(' ')[0].ToLowerInvariant()
 if($expected -notmatch '^[a-f0-9]{64}$'){Reject 'PACKAGE_INVALID' 'SHA256.txt is invalid.'}
 if((Get-Digest $payload) -cne $expected){Reject 'BRIDGE_PAYLOAD_MISMATCH' 'Bridge payload hash mismatch.'}
 $running=@(Get-Process aivoice -ErrorAction SilentlyContinue|Where-Object {$_.Path -eq (Join-Path $EditorRoot 'aivoice.exe')})
 if($running.Count){Reject 'EDITOR_RUNNING' 'Close the original editor before replacing its DLL.'}
 if(!(Test-Path -LiteralPath $target -PathType Leaf)){Reject 'TARGET_MISSING' 'The editor does not contain window_size_plugin.dll.'}
 $backupExists=Test-Path -LiteralPath $backup -PathType Leaf
 $targetIsBridge=Test-BridgeDll $target

 if($Uninstall){
  if(!$targetIsBridge){
   $action='already-original'
   @{ok=$true;action=$action;target=$target;backup=$backup;at=(Get-Date).ToString('o')}|
    ConvertTo-Json -Depth 4|Set-Content -LiteralPath $log -Encoding utf8
   exit 0
  }
  if(!$backupExists){Reject 'BACKUP_MISSING' 'The bridge is installed but aivoice2_window_size_original.dll is missing. Repair or reinstall the official Editor before uninstalling.'}
  Copy-Item -LiteralPath $backup -Destination $target -Force
  if((Get-Digest $target) -cne (Get-Digest $backup)){throw 'Restoration verification failed.'}
  $action='restored'
  @{ok=$true;action=$action;target=$target;backup=$backup;at=(Get-Date).ToString('o')}|
   ConvertTo-Json -Depth 4|Set-Content -LiteralPath $log -Encoding utf8
  exit 0
 }

 if(!$targetIsBridge){
  $targetHash=Get-Digest $target
  if($backupExists){
   $backupHash=Get-Digest $backup
   if($backupHash -cne $targetHash){
    $tag=[guid]::NewGuid().ToString('N')
    $archive="$backup.stale-$($backupHash.Substring(0,12))-$tag.bak"
    Move-Item -LiteralPath $backup -Destination $archive -Force
    $archivedBackup=$archive
    $backupExists=$false
   }
  }
  if(!$backupExists){
   Copy-Item -LiteralPath $target -Destination $backup -Force
   if((Get-Digest $backup) -cne $targetHash){throw 'Original plugin backup verification failed.'}
  }
 }elseif(!$backupExists){
  Reject 'BACKUP_MISSING' 'The bridge is installed but aivoice2_window_size_original.dll is missing. Repair or reinstall the official Editor before installing again.'
 }

 if((Get-Digest $target) -cne $expected){
  try{Copy-Item -LiteralPath $payload -Destination $target -Force}
  catch{
   if($backupExists){Copy-Item -LiteralPath $backup -Destination $target -Force}
   throw
  }
 }
 if((Get-Digest $target) -cne $expected){
  if($backupExists){Copy-Item -LiteralPath $backup -Destination $target -Force}
  throw 'Installed DLL verification failed; original plugin restored.'
 }
 $action='installed'
 @{ok=$true;action=$action;target=$target;backup=$backup;sha256=$expected;archived_backup=$archivedBackup;at=(Get-Date).ToString('o')}|
  ConvertTo-Json -Depth 4|Set-Content -LiteralPath $log -Encoding utf8
}catch{
 $code=if($_.Exception.Data.Contains('code')){$_.Exception.Data['code']}else{'INSTALLATION_ERROR'}
 @{ok=$false;code=$code;message=$_.Exception.Message;action=$action;archived_backup=$archivedBackup;target=(Join-Path $EditorRoot $pluginFile);backup=(Join-Path $EditorRoot $originalFile);at=(Get-Date).ToString('o')}|
  ConvertTo-Json -Depth 4|Set-Content -LiteralPath $log -Encoding utf8
 Write-Error $_
 exit 1
}