param(
    [Parameter(Mandatory = $true)]
    [string]$Folder,

    [string]$FallbackFolder,

    [Parameter(Mandatory = $true)]
    [string]$Icon
)

$ErrorActionPreference = "Stop"
$LogPath = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) "ApplyIcon.log"

function Write-Log {
    param([string]$Message)

    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    try {
        Add-Content -LiteralPath $LogPath -Value "[$timestamp] $Message" -Encoding ASCII
    } catch {
        # Logging is diagnostic only; never block the context-menu action.
    }
}

function Update-ExplorerIconCache {
    param([string[]]$UpdatedFolders)

    $SHCNE_UPDATEDIR = 0x00001000
    $SHCNE_UPDATEITEM = 0x00002000
    $SHCNE_ASSOCCHANGED = 0x08000000
    $SHCNF_PATHW = 0x0005
    $SHCNF_FLUSH = 0x1000

    foreach ($UpdatedFolder in $UpdatedFolders) {
        [Native]::SHChangeNotify($SHCNE_UPDATEDIR, ($SHCNF_PATHW -bor $SHCNF_FLUSH), $UpdatedFolder, $null)
        [Native]::SHChangeNotify($SHCNE_UPDATEITEM, ($SHCNF_PATHW -bor $SHCNF_FLUSH), $UpdatedFolder, $null)
    }

    [Native]::SHChangeNotifyAssoc($SHCNE_ASSOCCHANGED, 0, [IntPtr]::Zero, [IntPtr]::Zero)

    $Ie4uinit = Join-Path $env:WINDIR "System32\ie4uinit.exe"
    if (Test-Path -Path $Ie4uinit -PathType Leaf) {
        Start-Process -FilePath $Ie4uinit -ArgumentList "-show" -WindowStyle Hidden
    }

    try {
        $TargetViews = @()
        foreach ($UpdatedFolder in $UpdatedFolders) {
            $TargetViews += $UpdatedFolder
            $TargetViews += Split-Path -Parent $UpdatedFolder
        }

        $TargetViews = @($TargetViews | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique)
        $Shell = New-Object -ComObject Shell.Application

        foreach ($Window in $Shell.Windows()) {
            try {
                $ViewPath = $Window.Document.Folder.Self.Path
                if ($TargetViews -contains $ViewPath) {
                    $Window.Refresh()
                }
            } catch {
            }
        }
    } catch {
    }
}

try {
    Write-Log "Started. Folder='$Folder' FallbackFolder='$FallbackFolder' Icon='$Icon'"

    if (-not (Test-Path -Path $Icon -PathType Leaf)) {
        throw "Icon file not found: $Icon"
    }

    Add-Type @"
using System.Runtime.InteropServices;
public static class Native {
 [DllImport("shell32.dll", CharSet=CharSet.Unicode)] public static extern void SHChangeNotify(int wEventId,int uFlags,string dwItem1,string dwItem2);
 [DllImport("shell32.dll", EntryPoint="SHChangeNotify")] public static extern void SHChangeNotifyAssoc(int wEventId,int uFlags,System.IntPtr dwItem1,System.IntPtr dwItem2);
}
"@

    $AppliedCount = 0
    $UpdatedFolders = @()
    $CandidateFolders = @($Folder, $FallbackFolder | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique)

    foreach ($Folder in $CandidateFolders) {
        if (-not (Test-Path -Path $Folder -PathType Container)) {
            Write-Log "Skipping invalid folder token: $Folder"
            continue
        }

        $IniPath = Join-Path $Folder "desktop.ini"

        if (Test-Path -Path $IniPath) {
            & attrib.exe -h -s $IniPath 2>$null
        }

        "[.ShellClassInfo]`nIconResource=$Icon,0" | Set-Content -Path $IniPath -Force -Encoding ASCII
        & attrib.exe +s $Folder
        & attrib.exe +h +s $IniPath
        [System.IO.Directory]::SetLastWriteTime($Folder, [DateTime]::Now)

        $AppliedCount++
        $UpdatedFolders += $Folder
        Write-Log "Applied icon to: $Folder"
    }

    if ($AppliedCount -eq 0) {
        throw "No valid folder path was received. Raw tokens: $Folder, $FallbackFolder"
    }

    Update-ExplorerIconCache -UpdatedFolders $UpdatedFolders
    Write-Log "Completed. AppliedCount=$AppliedCount"
} catch {
    Write-Log "ERROR: $($_.Exception.Message)"
    throw
}
