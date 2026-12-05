<#
.SYNOPSIS
    在 GitHub 账号下创建公开仓库并推送本目录内容。

.DESCRIPTION
    自动按顺序获取 GitHub 令牌：
      1) -Token 参数
      2) $env:GITHUB_TOKEN / $env:GH_TOKEN
      3) Windows 凭据管理器里 Git Credential Manager 存的 GitHub 凭据
      4) 交互输入（去 https://github.com/settings/tokens 生成，勾 repo 权限）
    拿到令牌后：验证身份 → 创建公开仓库（已存在则跳过）→ 推送 → 输出地址。

.PARAMETER Token
    GitHub Personal Access Token，需 repo 权限。缺省时自动获取。

.PARAMETER RepoName
    仓库名，默认 ai-offensive-security-handbook。

.PARAMETER Owner
    账号名，默认取当前 git 配置的 user.name。

.EXAMPLE
    .\publish.ps1
.EXAMPLE
    .\publish.ps1 -Token ghp_xxxxxxxxxxxx
#>
param(
    [string]$Token = '',
    [string]$RepoName = 'ai-offensive-security-handbook',
    [string]$Owner = ''
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Root = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path (Join-Path $Root 'README.md'))) { $Root = $PSScriptRoot }
Set-Location $Root

function Info($m) { Write-Host "[*] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[+] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[!] $m" -ForegroundColor Yellow }
function Err($m)  { Write-Host "[-] $m" -ForegroundColor Red }

# ---------- 0. 本地状态 ----------
Info "仓库目录: $Root"
if (-not (Test-Path (Join-Path $Root '.git'))) {
    Err "不是 git 仓库，请先 git init && git commit"
    exit 1
}
$branch = (& git rev-parse --abbrev-ref HEAD).Trim()
$commit = (& git rev-parse --short HEAD).Trim()
Ok "分支 $branch  提交 $commit  文件数 $((& git ls-files | Measure-Object).Count)"

if (-not $Owner) {
    $Owner = (& git config user.name).Trim()
    if (-not $Owner) { $Owner = 'tiancaichen656-sketch' }
}
Info "目标: github.com/$Owner/$RepoName"

# ---------- 1. 取令牌 ----------
function Get-CredManToken {
    $code = @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public class CredX {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct CREDENTIAL {
        public int Flags; public int Type;
        public string TargetName; public string Comment;
        public System.Runtime.InteropServices.ComTypes.FILETIME LastWritten;
        public int CredentialBlobSize; public IntPtr CredentialBlob;
        public int Persist; public int AttributeCount; public IntPtr Attributes;
        public string TargetAlias; public string UserName;
    }
    [StructLayout(LayoutKind.Sequential)]
    public struct DATA_BLOB { public int cbData; public IntPtr pbData; }
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    public static extern bool CredReadW(string target, int type, int flags, out IntPtr cred);
    [DllImport("advapi32.dll")]
    public static extern void CredFree(IntPtr cred);
    [DllImport("crypt32.dll", SetLastError = true)]
    public static extern bool CryptUnprotectData(ref DATA_BLOB pIn, IntPtr desc, ref DATA_BLOB entropy, IntPtr reserved, IntPtr prompt, int flags, ref DATA_BLOB pOut);
    public static string Read(string target) {
        IntPtr p;
        if (!CredReadW(target, 1, 0, out p)) return null;
        CREDENTIAL c = (CREDENTIAL)Marshal.PtrToStructure(p, typeof(CREDENTIAL));
        byte[] raw = new byte[c.CredentialBlobSize];
        if (c.CredentialBlobSize > 0) Marshal.Copy(c.CredentialBlob, raw, 0, c.CredentialBlobSize);
        CredFree(p);
        string plain = Encoding.UTF8.GetString(raw);
        try {
            DATA_BLOB dIn = new DATA_BLOB(); DATA_BLOB ent = new DATA_BLOB(); DATA_BLOB dOut = new DATA_BLOB();
            dIn.cbData = raw.Length; dIn.pbData = Marshal.AllocHGlobal(raw.Length);
            Marshal.Copy(raw, 0, dIn.pbData, raw.Length);
            ent.cbData = 0; ent.pbData = IntPtr.Zero;
            if (CryptUnprotectData(ref dIn, IntPtr.Zero, ref ent, IntPtr.Zero, IntPtr.Zero, 0, ref dOut)) {
                byte[] dec = new byte[dOut.cbData];
                Marshal.Copy(dOut.pbData, dec, 0, dOut.cbData);
                plain = Encoding.UTF8.GetString(dec);
            }
            Marshal.FreeHGlobal(dIn.pbData);
        } catch { }
        return plain;
    }
}
'@
    try {
        Add-Type -TypeDefinition $code -Language CSharp -ErrorAction Stop
    } catch { }
    foreach ($t in @("GitHub - https://api.github.com/$Owner", "git:https://github.com")) {
        try {
            $v = [CredX]::Read($t)
            if ($v -and $v.Length -ge 20) { return $v }
        } catch { }
    }
    return $null
}

function Test-Token([string]$t) {
    try {
        $h = @{ 'Authorization' = "token $t"; 'User-Agent' = 'publish-script'; 'Accept' = 'application/vnd.github+json' }
        $me = Invoke-RestMethod -Uri 'https://api.github.com/user' -Headers $h -TimeoutSec 20
        if ($me.login) { return $me.login }
        return $null
    } catch { return $null }
}

if (-not $Token) { $Token = $env:GITHUB_TOKEN }
if (-not $Token) { $Token = $env:GH_TOKEN }
if (-not $Token) {
    Info "尝试从凭据管理器读取..."
    $Token = Get-CredManToken
}

$login = $null
if ($Token) {
    $login = Test-Token $Token
    if ($login) { Ok "令牌有效，账号: $login" }
    else { Warn "从系统取到的令牌已失效，需要手动提供" ; $Token = '' }
}

if (-not $Token) {
    Warn "需要一个 GitHub 令牌（只需一次）"
    Write-Host ""
    Write-Host "  打开: https://github.com/settings/tokens/new" -ForegroundColor White
    Write-Host "  Note 随便填，Expiration 选 30 days，勾选 repo 这一项，生成后复制" -ForegroundColor Gray
    Write-Host ""
    $sec = Read-Host "粘贴令牌（输入不显示）" -AsSecureString
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
    $Token = [Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    $Token = $Token.Trim()
    $login = Test-Token $Token
    if (-not $login) { Err "令牌无效，退出"; exit 1 }
    Ok "令牌有效，账号: $login"
}

$hdr = @{ 'Authorization' = "token $Token"; 'User-Agent' = 'publish-script'; 'Accept' = 'application/vnd.github+json' }

# ---------- 2. 创建仓库 ----------
$exists = $false
try {
    $repo = Invoke-RestMethod -Uri "https://api.github.com/repos/$Owner/$RepoName" -Headers $hdr -TimeoutSec 20
    $exists = $true
    Ok "仓库已存在: $($repo.html_url)"
} catch {
    if ($_.Exception.Response.StatusCode.value__ -eq 404) { $exists = $false }
    else { Warn "查询仓库失败: $($_.Exception.Message)" }
}

if (-not $exists) {
    $desc = 'AI 红队手册 — LLM / Agent / RAG / MCP 系统的攻击面地图、利用链与实战清单（中文整理自 HackTricks AI Security 章节）'
    $body = @{
        name          = $RepoName
        description   = $desc
        private       = $false
        has_issues    = $true
        has_wiki      = $false
        auto_init     = $false
    } | ConvertTo-Json
    try {
        $repo = Invoke-RestMethod -Uri 'https://api.github.com/user/repos' -Method Post -Headers $hdr -Body $body -ContentType 'application/json' -TimeoutSec 30
        Ok "已创建公开仓库: $($repo.html_url)"
    } catch {
        Err "创建仓库失败: $($_.Exception.Message)"
        $r = $_.Exception.Response
        if ($r) {
            $sr = New-Object IO.StreamReader($r.GetResponseStream())
            Write-Host $sr.ReadToEnd()
        }
        exit 1
    }
}

$remote = "https://github.com/$Owner/$RepoName.git"

# ---------- 3. 推送 ----------
Info "配置 remote"
& git remote remove origin 2>$null | Out-Null
& git remote add origin $remote

$basic = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("x-access-token:$Token"))
Info "推送 $branch -> origin/$branch"
& git -c "http.https://github.com/.extraheader=AUTHORIZATION: basic $basic" push -u origin $branch 2>&1 | ForEach-Object { Write-Host "    $_" }

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Ok "完成 → $($repo.html_url)"
} else {
    Err "推送失败，退出码 $LASTEXITCODE"
    Warn "若提示分支已存在或不一致，试: git push -u origin $branch --force"
}
