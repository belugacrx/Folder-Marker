$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ParentDir = Split-Path -Parent $ScriptDir
$ApplyScript = Join-Path $ScriptDir "ApplyIcon.ps1"
$HiddenRunner = Join-Path $ScriptDir "RunHidden.vbs"
$MenuKey = "HKCU:\Software\Classes\Directory\shell\ChangeFolderIcon"

function Get-SafeKeyName {
    param([string]$Name)

    $safeName = $Name -replace "[^A-Za-z0-9_-]", "_"
    if ([string]::IsNullOrWhiteSpace($safeName)) {
        return "Icon"
    }

    return $safeName
}

function ConvertTo-CommandArgument {
    param([string]$Value)

    return '"' + ($Value -replace '"', '\"') + '"'
}

if (-not (Test-Path -LiteralPath $ApplyScript -PathType Leaf)) {
    throw "Missing ApplyIcon.ps1 next to this installer."
}

if (-not (Test-Path -LiteralPath $HiddenRunner -PathType Leaf)) {
    throw "Missing RunHidden.vbs next to this installer."
}

$ParentIcons = @(Get-ChildItem -LiteralPath $ParentDir -Filter "*.ico" -File -ErrorAction SilentlyContinue | Sort-Object Name)
$ScriptIcons = @(Get-ChildItem -LiteralPath $ScriptDir -Filter "*.ico" -File -ErrorAction SilentlyContinue | Sort-Object Name)

if ($ParentIcons.Count -gt 0) {
    $IconFolder = $ParentDir
    $Icons = $ParentIcons
} else {
    $IconFolder = $ScriptDir
    $Icons = $ScriptIcons
}

if ($Icons.Count -eq 0) {
    throw "No .ico files found in '$ParentDir' or '$ScriptDir'."
}

if (Test-Path -LiteralPath $MenuKey) {
    Remove-Item -LiteralPath $MenuKey -Recurse -Force
}

$AppIcon = Join-Path $ScriptDir "app.ico"
$MenuIcon = if (Test-Path -LiteralPath $AppIcon -PathType Leaf) { $AppIcon } else { $Icons[0].FullName }

New-Item -Path $MenuKey -Force | Out-Null
New-ItemProperty -Path $MenuKey -Name "MUIVerb" -Value "Change Folder Icon" -PropertyType String -Force | Out-Null
New-ItemProperty -Path $MenuKey -Name "Icon" -Value $MenuIcon -PropertyType String -Force | Out-Null
New-ItemProperty -Path $MenuKey -Name "Position" -Value "Top" -PropertyType String -Force | Out-Null
New-ItemProperty -Path $MenuKey -Name "SubCommands" -Value "" -PropertyType String -Force | Out-Null

$ShellKey = Join-Path $MenuKey "shell"
New-Item -Path $ShellKey -Force | Out-Null

$index = 0
foreach ($Icon in $Icons) {
    $index++
    $DisplayName = [System.IO.Path]::GetFileNameWithoutExtension($Icon.Name)
    $KeyName = "{0:D2}_{1}" -f $index, (Get-SafeKeyName $DisplayName)
    $IconKey = Join-Path $ShellKey $KeyName
    $CommandKey = Join-Path $IconKey "command"

    New-Item -Path $IconKey -Force | Out-Null
    New-ItemProperty -Path $IconKey -Name "MUIVerb" -Value $DisplayName -PropertyType String -Force | Out-Null
    New-ItemProperty -Path $IconKey -Name "Icon" -Value $Icon.FullName -PropertyType String -Force | Out-Null

    New-Item -Path $CommandKey -Force | Out-Null
    $Command = "wscript.exe //B //NoLogo {0} ""%1"" ""%V"" {1}" -f (ConvertTo-CommandArgument $HiddenRunner), (ConvertTo-CommandArgument $Icon.FullName)
    Set-Item -Path $CommandKey -Value $Command
}

Write-Host "Installed folder icon menu."
Write-Host "Icon folder: $IconFolder"
Write-Host "Menu entries: $($Icons.Count)"
Write-Host "If File Explorer already has a menu open, close it and right-click a folder again."
