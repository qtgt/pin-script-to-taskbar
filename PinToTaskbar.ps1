param (
    [string]$RealScriptPath
)

if (-not $RealScriptPath -or -not (Test-Path $RealScriptPath)) {
    exit
}

$ScriptName = [System.IO.Path]::GetFileNameWithoutExtension($RealScriptPath)
$Extension = [System.IO.Path]::GetExtension($RealScriptPath).ToLower()

# 1. 在临时目录下创建一个“同名”的虚假 EXE
$TempDir = "$env:TEMP\TaskbarPinning"
if (-not (Test-Path $TempDir)) { New-Item -ItemType Directory -Path $TempDir | Out-Null }
$FakeExePath = Join-Path $TempDir "$ScriptName.exe"
New-Item -ItemType File -Path $FakeExePath -Force | Out-Null

# 2. 引导用户手动固定
Add-Type -AssemblyName System.Windows.Forms
$PromptText = "系统已为您生成了临时伪装文件。`n`n请在弹出的文件夹中：`n1. 右键 [ $ScriptName.exe ]`n2. 选择 [ 固定到任务栏 ] `n`n【重要】固定成功后，请返回此弹窗并点击 [确定]。`n脚本将自动修改快捷方式并清理临时文件。"

# 自动打开资源管理器并高亮选中生成的临时 EXE
Start-Process explorer.exe -ArgumentList "/select, `"$FakeExePath`""

# 弹出信息框等待用户操作
$Result = [System.Windows.Forms.MessageBox]::Show($PromptText, "右键一键固定工具", "OKCancel", "Information")

if ($Result -eq "OK") {
    # 3. 定位系统自动生成的任务栏快捷方式
    $TaskbarFolder = "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar"
    $TargetLnkPath = Join-Path $TaskbarFolder "$ScriptName.lnk"

    if (Test-Path $TargetLnkPath) {
        # 4. 修改快捷方式指向真实的宿主程序和脚本路径
        $WshShell = New-Object -ComObject WScript.Shell
        $Shortcut = $WshShell.CreateShortcut($TargetLnkPath)

        if ($Extension -eq ".py") {
            $Shortcut.TargetPath = "pythonw.exe"
            $Shortcut.Arguments = "`"$RealScriptPath`""
            $Shortcut.IconLocation = "python.exe, 0" 
        } else {
            $Shortcut.TargetPath = "C:\Windows\System32\cmd.exe"
            $Shortcut.Arguments = "/c `"$RealScriptPath`""
            $Shortcut.IconLocation = "C:\Windows\System32\imageres.dll, 99" 
        }

        $Shortcut.WorkingDirectory = [System.IO.Path]::GetDirectoryName($RealScriptPath)
        $Shortcut.Save()

        # 5. 【硬核防合并】写入唯一的 AppID
        try {
            $Shell = New-Object -ComObject Shell.Application
            $Folder = $Shell.NameSpace($TaskbarFolder)
            $Item = $Folder.ParseName("$ScriptName.lnk")
            $ShellLink = $Item.GetLink
            
            $UniqueAppID = "MyCustomScript.Taskbar.$ScriptName"
            $ShellLink.SetPropertyValue("System.AppUserModel.ID", $UniqueAppID)
            $ShellLink.Save()
        } catch {
            # 忽略写入失败
        }

        # 6. 【高能避坑】不重启 Explorer，通过 Win32 API 广播通知系统刷新任务栏缓存
        $Signature = @"
        [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Auto)]
        public static extern IntPtr SendMessageTimeout(
            IntPtr hWnd, 
            uint Msg, 
            IntPtr wParam, 
            string lParam, 
            uint fuFlags, 
            uint uTimeout, 
            out IntPtr lpdwResult
        );
"@
        $User32 = Add-Type -MemberDefinition $Signature -Name "User32Update" -Namespace "Win32" -PassThru
        $HWND_BROADCAST = [IntPtr]0xffff
        $WM_SETTINGCHANGE = 0x001a
        $result = [IntPtr]::Zero
        
        # 广播“TraySettings”和“Environment”变更，强制任务栏无缝重载缓存
        [void]$User32::SendMessageTimeout($HWND_BROADCAST, $WM_SETTINGCHANGE, [IntPtr]::Zero, "TraySettings", 2, 2000, [ref]$result)
        [void]$User32::SendMessageTimeout($HWND_BROADCAST, $WM_SETTINGCHANGE, [IntPtr]::Zero, "Environment", 2, 2000, [ref]$result)

        [System.Windows.Forms.MessageBox]::Show("任务栏快捷方式修改成功，独立图标已无缝生效！", "成功", "OK", "Information") | Out-Null
    } else {
        [System.Windows.Forms.MessageBox]::Show("未检测到固定的快捷方式，请确认您是否点击了‘固定到任务栏’。", "错误", "OK", "Error") | Out-Null
    }
}

# 7. 彻底清理临时生成的虚假 EXE
if (Test-Path $FakeExePath) {
    Remove-Item $FakeExePath -Force
}