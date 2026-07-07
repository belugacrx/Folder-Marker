$ErrorActionPreference = "Stop"

$MenuKey = "HKCU:\Software\Classes\Directory\shell\ChangeFolderIcon"

if (Test-Path -LiteralPath $MenuKey) {
    Remove-Item -LiteralPath $MenuKey -Recurse -Force
    Write-Host "Removed folder icon menu."
} else {
    Write-Host "Folder icon menu is not installed."
}
