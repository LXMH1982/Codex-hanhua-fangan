Option Explicit

Dim shell, fso, launcher, command
Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")

launcher = fso.GetParentFolderName(WScript.ScriptFullName) & "\launch-chatgpt-zh-cn.ps1"
command = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & launcher & """"

shell.Run command, 0, False
