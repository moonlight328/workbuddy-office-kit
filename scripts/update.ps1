<#
.SYNOPSIS
    WorkBuddy 全员办公提效套件（workbuddy-office-kit）Windows 一键更新与源切换脚本。

.DESCRIPTION
    100% 兼容 Windows PowerShell 5.1：
    - 自动读取 ~/.workbuddy/office-kit-source.json 中记录的更新源；
    - 支持一键切换仓库源（例如从 GitHub 切换到公司内部类 GitHub 仓库或离线 ZIP）；
    - 支持 -CheckOnly 只检查当前版本、已装技能与模板保护状态，不改动任何文件；
    - 更新时仅更新套件声明的 6 个技能，完整保留 ~/.workbuddy/office-kit-templates/ 中的用户自定义模板。

.EXAMPLE
    .\scripts\update.ps1
.EXAMPLE
    .\scripts\update.ps1 -CheckOnly
.EXAMPLE
    .\scripts\update.ps1 -RepoUrl "https://git.company.internal/office/workbuddy-office-kit" -SourceType gitlab
.EXAMPLE
    .\scripts\update.ps1 -LocalPath "D:\Downloads\workbuddy-office-kit-v1.1.0.zip"
#>

[CmdletBinding()]
param(
    [string]$RepoUrl = "",
    [string]$Branch = "",
    [string]$SourceType = "",
    [string]$ZipUrl = "",
    [string]$ZipUrlTemplate = "",
    [string]$LocalPath = "",
    [string]$WorkBuddyDir = "",
    [switch]$CheckOnly,
    [switch]$RegisterMarketplace
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

try {
    [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
} catch {
}

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch {
}

function Write-Info {
    param([string]$Message)
    Write-Host "[信息] $Message" -ForegroundColor Cyan
}

function Write-Ok {
    param([string]$Message)
    Write-Host "[成功] $Message" -ForegroundColor Green
}

function Write-Warn {
    param([string]$Message)
    Write-Host "[提示] $Message" -ForegroundColor Yellow
}

function Write-Err {
    param([string]$Message)
    Write-Host "[错误] $Message" -ForegroundColor Red
}

function Read-JsonFile {
    param([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) {
        return $null
    }
    $raw = [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
    return ($raw | ConvertFrom-Json)
}

function Get-ObjectPropertyValue {
    param(
        [object]$Obj,
        [string]$Name,
        [object]$Default = $null
    )
    if ($null -eq $Obj) {
        return $Default
    }
    $prop = $Obj.PSObject.Properties[$Name]
    if ($null -eq $prop) {
        return $Default
    }
    return $prop.Value
}

function Resolve-WorkBuddyRoot {
    param([string]$OverrideDir)
    if (-not [string]::IsNullOrWhiteSpace($OverrideDir)) {
        return $OverrideDir.Trim()
    }
    if (-not [string]::IsNullOrWhiteSpace($env:WORKBUDDY_CONFIG_DIR)) {
        return $env:WORKBUDDY_CONFIG_DIR.Trim()
    }
    return (Join-Path -Path $env:USERPROFILE -ChildPath ".workbuddy")
}

function Test-IsPlaceholderUrl {
    param([string]$Url)
    if ([string]::IsNullOrWhiteSpace($Url)) {
        return $true
    }
    if ($Url -match "<[^>]+>" -or $Url -match "your-org-or-user" -or $Url -match "你的用户名") {
        return $true
    }
    return $false
}

$scriptDir = Split-Path -Path $MyInvocation.MyCommand.Path -Parent
$installScript = Join-Path -Path $scriptDir -ChildPath "install.ps1"
$localKitRoot = Split-Path -Path $scriptDir -Parent
$localKitConfigPath = Join-Path -Path $localKitRoot -ChildPath "kit-source.config.json"

$effectiveWorkBuddyDir = Resolve-WorkBuddyRoot -OverrideDir $WorkBuddyDir
$sourceConfigPath = Join-Path -Path $effectiveWorkBuddyDir -ChildPath "office-kit-source.json"
$skillsDir = Join-Path -Path $effectiveWorkBuddyDir -ChildPath "skills"
$templatesDir = Join-Path -Path $effectiveWorkBuddyDir -ChildPath "office-kit-templates"

$savedConfig = Read-JsonFile -Path $sourceConfigPath
$repoConfig = Read-JsonFile -Path $localKitConfigPath

# Resolve effective source parameters (CLI overrides > saved user config > local kit config)
$switchingRepo = -not [string]::IsNullOrWhiteSpace($RepoUrl)
$switchingLocal = -not [string]::IsNullOrWhiteSpace($LocalPath)

$finalRepoUrl = $RepoUrl
if ([string]::IsNullOrWhiteSpace($finalRepoUrl) -and (-not $switchingLocal)) {
    $finalRepoUrl = [string](Get-ObjectPropertyValue -Obj $savedConfig -Name "repoUrl" -Default "")
    if ([string]::IsNullOrWhiteSpace($finalRepoUrl)) {
        $finalRepoUrl = [string](Get-ObjectPropertyValue -Obj $repoConfig -Name "repoUrl" -Default "")
    }
}

$finalBranch = $Branch
if ([string]::IsNullOrWhiteSpace($finalBranch)) {
    $finalBranch = [string](Get-ObjectPropertyValue -Obj $savedConfig -Name "branch" -Default "")
    if ([string]::IsNullOrWhiteSpace($finalBranch)) {
        $finalBranch = [string](Get-ObjectPropertyValue -Obj $repoConfig -Name "branch" -Default "main")
    }
}

$finalSourceType = $SourceType
if ([string]::IsNullOrWhiteSpace($finalSourceType) -and (-not $switchingRepo) -and (-not $switchingLocal)) {
    $finalSourceType = [string](Get-ObjectPropertyValue -Obj $savedConfig -Name "sourceType" -Default "")
}

$finalZipUrl = $ZipUrl
if ([string]::IsNullOrWhiteSpace($finalZipUrl) -and (-not $switchingRepo) -and (-not $switchingLocal)) {
    $finalZipUrl = [string](Get-ObjectPropertyValue -Obj $savedConfig -Name "zipUrl" -Default "")
}

$finalZipTemplate = $ZipUrlTemplate
if ([string]::IsNullOrWhiteSpace($finalZipTemplate) -and (-not $switchingRepo) -and (-not $switchingLocal)) {
    $finalZipTemplate = [string](Get-ObjectPropertyValue -Obj $savedConfig -Name "zipUrlTemplate" -Default "")
}

$finalLocalPath = $LocalPath
if ([string]::IsNullOrWhiteSpace($finalLocalPath) -and [string]::IsNullOrWhiteSpace($finalZipUrl) -and (Test-IsPlaceholderUrl -Url $finalRepoUrl)) {
    $savedLocal = [string](Get-ObjectPropertyValue -Obj $savedConfig -Name "localSourcePath" -Default "")
    if ((-not [string]::IsNullOrWhiteSpace($savedLocal)) -and (Test-Path -LiteralPath $savedLocal)) {
        $finalLocalPath = $savedLocal
    } elseif (Test-Path -LiteralPath (Join-Path -Path $localKitRoot -ChildPath "skills")) {
        $finalLocalPath = $localKitRoot
    }
}

$shouldRegisterMarketplace = $RegisterMarketplace.IsPresent
if (-not $shouldRegisterMarketplace) {
    $prevMarketDir = [string](Get-ObjectPropertyValue -Obj $savedConfig -Name "marketplacePluginDir" -Default "")
    if (-not [string]::IsNullOrWhiteSpace($prevMarketDir)) {
        $shouldRegisterMarketplace = $true
    }
}

Write-Host ""
Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "  WorkBuddy 全员办公提效套件 - 更新与源管理工具" -ForegroundColor Cyan
Write-Host "=====================================================" -ForegroundColor Cyan

if ($CheckOnly.IsPresent) {
    $installedVer = [string](Get-ObjectPropertyValue -Obj $savedConfig -Name "installedVersion" -Default "未安装")
    $updatedAt = [string](Get-ObjectPropertyValue -Obj $savedConfig -Name "updatedAt" -Default "未知")
    $installMode = [string](Get-ObjectPropertyValue -Obj $savedConfig -Name "installMode" -Default "未知")
    $expectedSkills = @(
        "office-ask-guide",
        "office-writing-suite",
        "office-excel-analyst",
        "office-ppt-storyteller",
        "office-file-batch",
        "office-kit-manager"
    )

    Write-Info "本机配置文件：$sourceConfigPath"
    Write-Host "  当前已装版本：$installedVer"
    Write-Host "  上次安装方式：$installMode"
    Write-Host "  最近更新时间：$updatedAt"
    Write-Host "  当前更新源  ：$finalRepoUrl (类型: $finalSourceType, 分支: $finalBranch)"
    if (-not [string]::IsNullOrWhiteSpace($finalLocalPath)) {
        Write-Host "  本地离线源  ：$finalLocalPath"
    }

    Write-Host ""
    Write-Info "已装技能自检 ($skillsDir)："
    $presentCount = 0
    foreach ($skill in $expectedSkills) {
        $skillMd = Join-Path -Path (Join-Path -Path $skillsDir -ChildPath $skill) -ChildPath "SKILL.md"
        if (Test-Path -LiteralPath $skillMd) {
            Write-Ok "  [已就绪] $skill"
            $presentCount++
        } else {
            Write-Warn "  [未安装] $skill"
        }
    }

    Write-Host ""
    Write-Info "团队模板保护目录 ($templatesDir)："
    if (Test-Path -LiteralPath $templatesDir) {
        $tplFiles = @(Get-ChildItem -LiteralPath $templatesDir -File -ErrorAction SilentlyContinue)
        if ($tplFiles.Count -gt 0) {
            foreach ($f in $tplFiles) {
                Write-Host "  - $($f.Name) (最后修改: $($f.LastWriteTime.ToString('yyyy-MM-dd HH:mm')))"
            }
        } else {
            Write-Warn "  目录为空，运行安装/更新后将自动初始化默认模板。"
        }
    } else {
        Write-Warn "  目录尚未创建。"
    }

    Write-Host ""
    Write-Info "状态汇总：已就绪技能 $presentCount / $($expectedSkills.Count)。如需执行更新，请去掉 -CheckOnly 参数。"
    exit 0
}

if (-not (Test-Path -LiteralPath $installScript)) {
    Write-Err "未找到安装脚本：$installScript"
    exit 1
}

$installParams = @{
    WorkBuddyDir = $effectiveWorkBuddyDir
}

if (-not [string]::IsNullOrWhiteSpace($finalLocalPath)) {
    Write-Info "即将从本地目录/离线包更新技能，用户自定义模板将保持不变..."
    $installParams["LocalPath"] = $finalLocalPath
} else {
    if ([string]::IsNullOrWhiteSpace($finalZipUrl) -and (Test-IsPlaceholderUrl -Url $finalRepoUrl)) {
        Write-Err "当前尚未配置有效的远程更新源地址。"
        Write-Host "  用法示例：" -ForegroundColor Yellow
        Write-Host "  1) 指定远程仓库更新：.\scripts\update.ps1 -RepoUrl `"https://github.com/<组织或用户名>/workbuddy-office-kit`""
        Write-Host "  2) 切换内网 GitLab 源：.\scripts\update.ps1 -RepoUrl `"https://git.company.internal/team/workbuddy-office-kit`" -SourceType gitlab"
        Write-Host "  3) 本地离线包更新  ：.\scripts\update.ps1 -LocalPath `"D:\Downloads\workbuddy-office-kit.zip`""
        exit 1
    }
    Write-Info "即将从远程源更新技能 ($finalRepoUrl)，用户自定义模板将保持不变..."
    $installParams["ForceSource"] = $true
    if (-not [string]::IsNullOrWhiteSpace($finalRepoUrl)) {
        $installParams["RepoUrl"] = $finalRepoUrl
    }
    if (-not [string]::IsNullOrWhiteSpace($finalBranch)) {
        $installParams["Branch"] = $finalBranch
    }
    if (-not [string]::IsNullOrWhiteSpace($finalSourceType)) {
        $installParams["SourceType"] = $finalSourceType
    }
    if (-not [string]::IsNullOrWhiteSpace($finalZipUrl)) {
        $installParams["ZipUrl"] = $finalZipUrl
    }
    if (-not [string]::IsNullOrWhiteSpace($finalZipTemplate)) {
        $installParams["ZipUrlTemplate"] = $finalZipTemplate
    }
}

if ($shouldRegisterMarketplace) {
    $installParams["RegisterMarketplace"] = $true
}

& $installScript @installParams
exit $LASTEXITCODE
