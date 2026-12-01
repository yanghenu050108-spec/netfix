#requires -Version 5.1
<#
.SYNOPSIS
    上网一键修复 (NetFix) — detect a listening local HTTP proxy and align
    the current user's environment variables and the Windows system proxy.
.NOTES
    Windows 10/11, Windows PowerShell 5.1 or later. No administrator rights
    are required. This program will not invent a proxy port, will not turn
    the system proxy off unless you choose that advanced action, and will
    not delete application login data.
#>
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'

if ($PSVersionTable.PSVersion.Major -lt 5) {
    throw 'NetFix requires Windows PowerShell 5.1 or later.'
}

# WinForms must run in a single-threaded apartment.
if ([System.Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = 'powershell.exe'
    $psi.Arguments = "-NoProfile -STA -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    $psi.UseShellExecute = $true
    $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
    [void][System.Diagnostics.Process]::Start($psi)
    exit 0
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
[System.Windows.Forms.Application]::SetCompatibleTextRenderingDefault($false)

try {
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class NetFixNative {
    [DllImport("user32.dll")]
    public static extern bool SetProcessDPIAware();
    [DllImport("wininet.dll", SetLastError=true)]
    public static extern bool InternetSetOption(IntPtr hInternet, int dwOption, IntPtr lpBuffer, int dwBufferLength);
    [DllImport("user32.dll", SetLastError=true, CharSet=CharSet.Auto)]
    public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
    [DllImport("ntdll.dll")]
    public static extern int NtQueryInformationProcess(IntPtr p, int cls, ref PROCESS_BASIC_INFORMATION pbi, int size, out int ret);
    [DllImport("kernel32.dll", SetLastError=true)]
    public static extern IntPtr OpenProcess(uint acc, bool inherit, int processId);
    [DllImport("kernel32.dll", SetLastError=true)]
    public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr read);
    [DllImport("kernel32.dll")]
    public static extern bool CloseHandle(IntPtr h);
    [StructLayout(LayoutKind.Sequential)]
    public struct PROCESS_BASIC_INFORMATION {
        public IntPtr Reserved1;
        public IntPtr PebBaseAddress;
        public IntPtr Reserved2_0;
        public IntPtr Reserved2_1;
        public IntPtr UniqueProcessId;
        public IntPtr InheritedFromUniqueProcessId;
    }
    public static void BroadcastEnv() {
        UIntPtr result;
        SendMessageTimeout((IntPtr)0xffff, 0x1A, UIntPtr.Zero, "Environment", 2, 2000, out result);
    }
    public static void BroadcastInet() {
        InternetSetOption(IntPtr.Zero, 39, IntPtr.Zero, 0);
        InternetSetOption(IntPtr.Zero, 37, IntPtr.Zero, 0);
    }
    public static string[] GetProcessEnv(int processId) {
        IntPtr h = OpenProcess(0x0410, false, processId);
        if (h == IntPtr.Zero) return new string[] { "OPEN_FAILED" };
        try {
            var pbi = new PROCESS_BASIC_INFORMATION();
            int retLen;
            int st = NtQueryInformationProcess(h, 0, ref pbi, Marshal.SizeOf(pbi), out retLen);
            if (st != 0) return new string[] { "NTQ_FAILED" };
            byte[] peb = new byte[0x30];
            IntPtr n;
            if (!ReadProcessMemory(h, pbi.PebBaseAddress, peb, peb.Length, out n)) return new string[] { "READ_PEB_FAILED" };
            IntPtr procParams = (IntPtr)BitConverter.ToInt64(peb, 0x20);
            byte[] pparams = new byte[0x90];
            if (!ReadProcessMemory(h, procParams, pparams, pparams.Length, out n)) return new string[] { "READ_PARAMS_FAILED" };
            IntPtr envPtr = (IntPtr)BitConverter.ToInt64(pparams, 0x80);
            long envSize = (long)BitConverter.ToUInt64(pparams, 0x88);
            if (envPtr == IntPtr.Zero) return new string[0];
            if (envSize <= 0 || envSize > 1024 * 1024) envSize = 64 * 1024;
            byte[] env = new byte[(int)envSize];
            if (!ReadProcessMemory(h, envPtr, env, env.Length, out n)) {
                env = new byte[64 * 1024];
                if (!ReadProcessMemory(h, envPtr, env, env.Length, out n)) return new string[] { "READ_ENV_FAILED" };
            }
            string s = System.Text.Encoding.Unicode.GetString(env);
            var list = new System.Collections.Generic.List<string>();
            foreach (var part in s.Split(new char[] { '\0' }, StringSplitOptions.RemoveEmptyEntries)) {
                if (part.IndexOf('=') > 0) list.Add(part);
            }
            return list.ToArray();
        } finally { CloseHandle(h); }
    }
}
"@ -ErrorAction Stop
    [void][NetFixNative]::SetProcessDPIAware()
} catch {
    # The type may already exist in this session.
}

$script:Here = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($script:Here)) {
    $script:Here = Split-Path -Parent $MyInvocation.MyCommand.Path
}

. (Join-Path $script:Here 'NetFix.I18n.ps1')
. (Join-Path $script:Here 'NetFix.Core.ps1')
. (Join-Path $script:Here 'NetFix.UI.ps1')

try {
    $createdNew = $false
    $mutex = New-Object System.Threading.Mutex($true, 'NetFix.OneClickRepair.Singleton', [ref]$createdNew)
    if (-not $createdNew) {
        # Language is resolved after config load; use a bilingual message here.
        [void][System.Windows.Forms.MessageBox]::Show(
            "上网一键修复已经打开了。`r`nNetFix is already open.",
            '上网一键修复',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        )
        exit 0
    }
} catch {}

Ensure-NetFixDirs
[void](Read-NetFixConfig)
if ($script:ConfigPath) { Write-NetLog (T 'LogConfigLoaded' $script:ConfigPath) }
else { Write-NetLog (T 'LogConfigMissing') }

$form = Initialize-NetFixUi
Write-NetLog (T 'LogStarted')
try {
    [System.Windows.Forms.Application]::Run($form)
} finally {
    Write-NetLog (T 'LogExit')
}
