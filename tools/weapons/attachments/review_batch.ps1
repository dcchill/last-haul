param(
    [Parameter(Mandatory)][ValidatePattern('^[A-J]$')][string]$Batch,
    [Parameter(Mandatory)][ValidateSet('clay', 'export', 'verify')][string]$Stage,
    [string]$Blender = 'blender',
    [string]$Godot = './Godot_v4.7.2-stable_win64_console.exe'
)
# Windows PowerShell surfaces native stderr as error records even on success.
$ErrorActionPreference = 'Continue'
$toolPath = 'tools/weapons/attachments'
if ($Stage -eq 'clay') {
    & $Blender -b --python-exit-code 1 -P "$toolPath/build.py" -- $Batch clay
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    python "$toolPath/contact_sheet.py" $Batch clay
    exit $LASTEXITCODE
}
New-Item -ItemType Directory -Force .tmp | Out-Null
if ($Stage -eq 'export') {
    & $Blender -b --python-exit-code 1 -P "$toolPath/build.py" -- $Batch export *> ".tmp/attachment-export-$Batch.log"
    if ($LASTEXITCODE -ne 0) { Get-Content ".tmp/attachment-export-$Batch.log" -Tail 30; exit $LASTEXITCODE }
    & $Blender -b --python-exit-code 1 -P "$toolPath/build.py" -- $Batch render *> ".tmp/attachment-render-$Batch.log"
    if ($LASTEXITCODE -ne 0) { Get-Content ".tmp/attachment-render-$Batch.log" -Tail 30; exit $LASTEXITCODE }
    python "$toolPath/contact_sheet.py" $Batch render
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
& $Godot --headless --path . --editor --import --log-file ".tmp/attachment-import-$Batch.log" *> ".tmp/attachment-import-$Batch-console.log"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $Godot --headless --path . --log-file ".tmp/attachment-validate-$Batch.log" "res://$toolPath/showroom.tscn" -- validate
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $Godot --path . --rendering-method gl_compatibility "res://$toolPath/showroom.tscn" -- capture $Batch
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
python "$toolPath/contact_sheet.py" $Batch host
exit $LASTEXITCODE

