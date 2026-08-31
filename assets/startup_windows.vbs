' startup_windows.vbs —— Windows 启动文件夹自启（跨用户/跨机通用）
' 放到 %APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\
' 全部靠环境变量配置，不写死用户名/版本/盘符：
'   APP_BIN  被守护脚本绝对路径（不设则取本 VBS 同目录下的 watchdog.js）
'   APP_NODE node 命令或路径（不设则用 PATH 里的 node）

On Error Resume Next

Set fso = CreateObject("Scripting.FileSystemObject")
Set ws  = CreateObject("WScript.Shell")

' node 命令：优先环境变量 APP_NODE，否则走 PATH 的 node
nodeCmd = ws.ExpandEnvironmentStrings("%APP_NODE%")
If nodeCmd = "%APP_NODE%" Or Trim(nodeCmd) = "" Then nodeCmd = "node"

' 目标脚本：优先 APP_BIN，否则取与本 VBS 同目录下同名 watchdog.js
binPath = ws.ExpandEnvironmentStrings("%APP_BIN%")
If binPath = "%APP_BIN%" Or Trim(binPath) = "" Then
    binPath = fso.BuildPath(fso.GetFile(WScript.ScriptFullName).ParentFolder, "watchdog.js")
End If

' 等待就绪（最多 90 秒，覆盖登录/解锁瞬间磁盘或运行时未挂载）
ready = False
For i = 1 To 90
    If fso.FileExists(binPath) Then
        ready = True
        Exit For
    End If
    WScript.Sleep 1000
Next

If ready Then
    ' 双引号包裹路径，兼容空格；0=隐藏窗口，False=不等待（看门狗后台常驻）
    ws.Run nodeCmd & " """ & binPath & """", 0, False
End If
