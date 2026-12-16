param(
 [string]$EditorRoot='C:\Program Files\AI\AIVoice2\AIVoice2Editor',
 [string]$OutFile
)
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath $EditorRoot).Path
$relativeFiles=@('aivoice.exe','data/app.so','Lib/AITalk/aitalk_engine.dll','window_size_plugin.dll','aivoice2_window_size_original.dll')
$records=@(foreach($relative in $relativeFiles){
 $filePath=Join-Path $root $relative
 if(!(Test-Path -LiteralPath $filePath -PathType Leaf)){[ordered]@{file=$relative;missing=$true};continue}
 $file=Get-Item -LiteralPath $filePath
 $digest=(Get-FileHash -LiteralPath $filePath -Algorithm SHA256).Hash.ToLowerInvariant()
 [ordered]@{file=$relative;bytes=$file.Length;file_version=$file.VersionInfo.FileVersion;product_version=$file.VersionInfo.ProductVersion;sha256=$digest}
})
$targetPath=Join-Path $root 'window_size_plugin.dll'
$targetBridge=$false
if(Test-Path -LiteralPath $targetPath -PathType Leaf){
 try{$targetBridge=[Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($targetPath)).Contains('AIVoice2Bridge_GetProtocolVersion')}catch{}
}
$report=[ordered]@{
 schema_version=2;
 read_only=$true;
 editor_version_independent=$true;
 files=$records;
 target_is_bridge_dll=$targetBridge;
 original_backup_present=(Test-Path -LiteralPath (Join-Path $root 'aivoice2_window_size_original.dll') -PathType Leaf);
 notes=@(
  'No license data, voice library contents, registry secrets, or absolute user paths are collected.',
  'No installer is run and no Editor file is modified.',
  'This build does not validate Editor file versions or SHA-256 fingerprints. A recognized bridge target proves only that this bridge is installed, not that the installed Editor is compatible.'
 )
}
$json=$report|ConvertTo-Json -Depth 8
if($OutFile){[IO.File]::WriteAllText([IO.Path]::GetFullPath($OutFile),$json+[Environment]::NewLine,[Text.UTF8Encoding]::new($false))}
Write-Output $json