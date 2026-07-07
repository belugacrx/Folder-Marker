Option Explicit

Dim shell, fso, scriptDir, applyScript, folder, fallbackFolder, icon, command

Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")

scriptDir = fso.GetParentFolderName(WScript.ScriptFullName)
applyScript = fso.BuildPath(scriptDir, "ApplyIcon.ps1")

folder = ""
fallbackFolder = ""
icon = ""

If WScript.Arguments.Count > 0 Then folder = WScript.Arguments(0)
If WScript.Arguments.Count > 1 Then fallbackFolder = WScript.Arguments(1)
If WScript.Arguments.Count > 2 Then icon = WScript.Arguments(2)

command = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File " & Quote(applyScript) & _
    " -Folder " & Quote(folder) & _
    " -FallbackFolder " & Quote(fallbackFolder) & _
    " -Icon " & Quote(icon)

shell.Run command, 0, False

Function Quote(value)
    Quote = Chr(34) & value & Chr(34)
End Function
