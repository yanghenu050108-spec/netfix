Option Explicit
' Silent launcher for 上网一键修复 (NetFix). Avoids a console window.
Dim sh, fso, dir, ps1, cmd
Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
ps1 = dir & "\NetFix.ps1"
If Not fso.FileExists(ps1) Then
  MsgBox "找不到 NetFix.ps1，请重新安装上网一键修复。" & vbCrLf & vbCrLf & "NetFix.ps1 was not found. Please reinstall NetFix.", vbCritical, "上网一键修复"
  WScript.Quit 1
End If
cmd = "powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & ps1 & """"
sh.Run cmd, 0, False
