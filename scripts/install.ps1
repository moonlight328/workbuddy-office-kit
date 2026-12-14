<#
.SYNOPSIS
    WorkBuddy 全员办公提效套件（workbuddy-office-kit）Windows 一键安装脚本。

.DESCRIPTION
    100% 兼容 Windows PowerShell 5.1，支持三种零门槛安装方式：
    1) Git 仓库在线克隆（本机已安装 git 时优先）；
    2) ZIP 压缩包直连下载解压（无 git 的纯小白 Windows 电脑自动回退，兼容 GitHub、GitLab、Gitea 与内网类 GitHub 仓库）；
    3) 本地目录或本地 ZIP 离线安装。

    安全保证：
    - 仅安装/更新本套件声明的 6 个技能，绝不覆盖 ~/.workbuddy/skills/ 下其他无关技能；
    - 首次将默认模板复制到 ~/.workbuddy/office-kit-templates/，已存在的用户自定义模板绝不覆盖。

.EXAMPLE
    .\scripts\install.ps1
.EXAMPLE
    .\scripts\install.ps1 -RepoUrl "https://github.com/<your-org-or-user>/workbuddy-office-kit"
.EXAMPLE
    .\scripts\install.ps1 -RepoUrl "https://git.company.internal/office/workbuddy-office-kit" -SourceType gitlab -Branch main
.EXAMPLE
    .\scripts\install.ps1 -LocalPath "D:\Downloads\workbuddy-office-kit.zip"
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
    [switch]$RegisterMarketplace,
    [switch]$ForceSource
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# Ensure UTF-8 console output where supported
try {
    [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
} catch {
}

# Enable TLS 1.2 for Windows PowerShell 5.1 HTTPS downloads
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch {
}

$DefaultSkills = @(
    "office-ask-guide",
    "office-writing-suite",
    "office-excel-analyst",
    "office-ppt-storyteller",
    "office-file-batch",
    "office-kit-manager"
)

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

function Join-PathParts {
    param([string[]]$Parts)
    $result = $Parts[0]
    for ($i = 1; $i -lt $Parts.Length; $i++) {
        $result = Join-Path -Path $result -ChildPath $Parts[$i]
    }
    return $result
}

function Write-Utf8NoBom {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Content
    )
    $parent = Split-Path -Path $Path -Parent
    if ($parent -and (-not (Test-Path -LiteralPath $parent))) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $encoding = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $encoding)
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

function Normalize-RepoUrl {
    param([string]$Url)
    if ([string]::IsNullOrWhiteSpace($Url)) {
        return ""
    }
    $clean = $Url.Trim().TrimEnd("/")
    if ($clean.EndsWith(".git", [System.StringComparison]::OrdinalIgnoreCase)) {
        $clean = $clean.Substring(0, $clean.Length - 4)
    }
    return $clean
}

function Get-RepoNameFromUrl {
    param([string]$Url)
    $clean = Normalize-RepoUrl -Url $Url
    if ([string]::IsNullOrWhiteSpace($clean)) {
        return "workbuddy-office-kit"
    }
    $segments = $clean.Split("/")
    $last = $segments[$segments.Length - 1]
    if ([string]::IsNullOrWhiteSpace($last)) {
        return "workbuddy-office-kit"
    }
    return $last
}

function Detect-SourceType {
    param(
        [string]$Url,
        [string]$ExplicitType
    )
    if (-not [string]::IsNullOrWhiteSpace($ExplicitType)) {
        return $ExplicitType.Trim().ToLowerInvariant()
    }
    if ([string]::IsNullOrWhiteSpace($Url)) {
        return "local"
    }
    $lower = $Url.ToLowerInvariant()
    if ($lower -match "github\.com") {
        return "github"
    }
    if ($lower -match "gitlab") {
        return "gitlab"
    }
    if ($lower -match "gitea" -or $lower -match "forgejo") {
        return "gitea"
    }
    return "generic-git"
}

function Get-DefaultZipTemplate {
    param([string]$Type)
    switch ($Type) {
        "github"      { return "{repoUrl}/archive/refs/heads/{branch}.zip" }
        "gitlab"      { return "{repoUrl}/-/archive/{branch}/{repoName}-{branch}.zip" }
        "gitea"       { return "{repoUrl}/archive/{branch}.zip" }
        "generic-git" { return "{repoUrl}/archive/refs/heads/{branch}.zip" }
        default       { return "" }
    }
}

function Expand-ZipTemplate {
    param(
        [string]$Template,
        [string]$BaseRepoUrl,
        [string]$TargetBranch
    )
    if ([string]::IsNullOrWhiteSpace($Template) -or [string]::IsNullOrWhiteSpace($BaseRepoUrl)) {
        return ""
    }
    $cleanUrl = Normalize-RepoUrl -Url $BaseRepoUrl
    $repoName = Get-RepoNameFromUrl -Url $cleanUrl
    $url = $Template.Replace("{repoUrl}", $cleanUrl)
    $url = $url.Replace("{branch}", $TargetBranch)
    $url = $url.Replace("{repoName}", $repoName)
    return $url
}

function Find-KitRootInDirectory {
    param([string]$SearchDir)
    if ((Test-Path -LiteralPath (Join-Path -Path $SearchDir -ChildPath "skills")) -and
        (Test-Path -LiteralPath (Join-Path -Path $SearchDir -ChildPath ".codebuddy-plugin"))) {
        return $SearchDir
    }
    $children = @(Get-ChildItem -LiteralPath $SearchDir -Directory -ErrorAction SilentlyContinue)
    foreach ($child in $children) {
        $candidateSkills = Join-Path -Path $child.FullName -ChildPath "skills"
        if (Test-Path -LiteralPath $candidateSkills) {
            return $child.FullName
        }
    }
    if (Test-Path -LiteralPath (Join-Path -Path $SearchDir -ChildPath "skills")) {
        return $SearchDir
    }
    return $null
}

function Extract-ZipArchiveSafe {
    param(
        [string]$ZipFilePath,
        [string]$DestinationDir
    )
    if (-not (Test-Path -LiteralPath $DestinationDir)) {
        New-Item -ItemType Directory -Path $DestinationDir -Force | Out-Null
    }
    try {
        Expand-Archive -LiteralPath $ZipFilePath -DestinationPath $DestinationDir -Force
    } catch {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [System.IO.Compression.ZipFile]::ExtractToDirectory($ZipFilePath, $DestinationDir)
    }
}

function Register-InLocalMarketplace {
    param(
        [string]$KitRootDir,
        [string]$WorkBuddyRootDir,
        [object]$PluginManifest
    )
    $marketplaceRoot = Join-PathParts @($WorkBuddyRootDir, "plugins", "marketplaces", "workbuddy-plugins-local")
    $pluginName = [string](Get-ObjectPropertyValue -Obj $PluginManifest -Name "name" -Default "workbuddy-office-kit")
    $pluginDesc = [string](Get-ObjectPropertyValue -Obj $PluginManifest -Name "description" -Default "WorkBuddy Office Kit")
    $pluginVersion = [string](Get-ObjectPropertyValue -Obj $PluginManifest -Name "version" -Default "1.0.0")
    $targetPluginDir = Join-Path -Path $marketplaceRoot -ChildPath $pluginName

    if (-not (Test-Path -LiteralPath $marketplaceRoot)) {
        New-Item -ItemType Directory -Path $marketplaceRoot -Force | Out-Null
    }
    if (Test-Path -LiteralPath $targetPluginDir) {
        Remove-Item -LiteralPath $targetPluginDir -Recurse -Force
    }
    New-Item -ItemType Directory -Path $targetPluginDir -Force | Out-Null

    $itemsToCopy = @(
        ".codebuddy-plugin",
        "ai.workbuddy",
        "skills",
        "team-templates",
        "kit-source.config.json",
        "README.md",
        "INSTALL_FOR_AI.md",
        "ONBOARDING_FOR_COLLEAGUES.md"
    )
    foreach ($item in $itemsToCopy) {
        $src = Join-Path -Path $KitRootDir -ChildPath $item
        if (Test-Path -LiteralPath $src) {
            Copy-Item -LiteralPath $src -Destination $targetPluginDir -Recurse -Force
        }
    }

    $marketManifestPath = Join-PathParts @($marketplaceRoot, ".codebuddy-plugin", "marketplace.json")
    $pluginsList = New-Object System.Collections.ArrayList
    $marketName = "workbuddy-plugins-local"
    $marketDesc = "workbuddy-plugins-local marketplace (auto-generated)"

    if (Test-Path -LiteralPath $marketManifestPath) {
        try {
            $existing = Read-JsonFile -Path $marketManifestPath
            $existingName = Get-ObjectPropertyValue -Obj $existing -Name "name" -Default ""
            if (-not [string]::IsNullOrWhiteSpace($existingName)) {
                $marketName = [string]$existingName
            }
            $existingDesc = Get-ObjectPropertyValue -Obj $existing -Name "description" -Default ""
            if (-not [string]::IsNullOrWhiteSpace($existingDesc)) {
                $marketDesc = [string]$existingDesc
            }
            $existingPlugins = Get-ObjectPropertyValue -Obj $existing -Name "plugins" -Default @()
            if ($null -ne $existingPlugins) {
                foreach ($entry in $existingPlugins) {
                    if ($null -ne $entry) {
                        $entryName = [string](Get-ObjectPropertyValue -Obj $entry -Name "name" -Default "")
                        $entrySource = [string](Get-ObjectPropertyValue -Obj $entry -Name "source" -Default "")
                        if ($entryName -ne $pluginName -and $entrySource -ne ("./" + $pluginName)) {
                            [void]$pluginsList.Add($entry)
                        }
                    }
                }
            }
        } catch {
            Write-Warn "读取现有 marketplace.json 失败，将重新生成标准清单：$($_.Exception.Message)"
        }
    }

    $newEntry = [ordered]@{
        name        = $pluginName
        source      = "./" + $pluginName
        description = $pluginDesc
        version     = $pluginVersion
    }
    [void]$pluginsList.Add($newEntry)

    $marketplaceObj = [ordered]@{
        name        = $marketName
        description = $marketDesc
        plugins     = @($pluginsList)
    }
    $jsonText = ($marketplaceObj | ConvertTo-Json -Depth 10) + "`n"
    Write-Utf8NoBom -Path $marketManifestPath -Content $jsonText
    return $targetPluginDir
}

# --- Main Installation Flow ---

$scriptDir = Split-Path -Path $MyInvocation.MyCommand.Path -Parent
$candidateLocalRoot = Split-Path -Path $scriptDir -Parent
$hasLocalCheckout = (Test-Path -LiteralPath (Join-Path -Path $candidateLocalRoot -ChildPath "skills")) -and
                    (Test-Path -LiteralPath (Join-Path -Path $candidateLocalRoot -ChildPath "kit-source.config.json"))

$localConfig = $null
if ($hasLocalCheckout) {
    try {
        $localConfig = Read-JsonFile -Path (Join-Path -Path $candidateLocalRoot -ChildPath "kit-source.config.json")
    } catch {
        $localConfig = $null
    }
}

$effectiveWorkBuddyDir = Resolve-WorkBuddyRoot -OverrideDir $WorkBuddyDir
$skillsTargetRoot = Join-Path -Path $effectiveWorkBuddyDir -ChildPath "skills"
$templatesTargetRoot = Join-Path -Path $effectiveWorkBuddyDir -ChildPath "office-kit-templates"
$sourceConfigPath = Join-Path -Path $effectiveWorkBuddyDir -ChildPath "office-kit-source.json"

$existingSourceConfig = $null
if (Test-Path -LiteralPath $sourceConfigPath) {
    try {
        $existingSourceConfig = Read-JsonFile -Path $sourceConfigPath
    } catch {
        $existingSourceConfig = $null
    }
}

Write-Host ""
Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "  WorkBuddy 全员办公提效套件 - 安装程序" -ForegroundColor Cyan
Write-Host "=====================================================" -ForegroundColor Cyan

$tempDir = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ("workbuddy-office-kit-" + [Guid]::NewGuid().ToString("N"))
$resolvedKitRoot = $null
$installMode = ""
$effectiveRepoUrl = $RepoUrl
$effectiveBranch = $Branch
$effectiveSourceType = $SourceType
$effectiveZipTemplate = $ZipUrlTemplate
$effectiveZipUrl = $ZipUrl
$effectiveLocalSourcePath = ""

try {
    $hasRemoteRequest = (-not [string]::IsNullOrWhiteSpace($RepoUrl)) -or
                        (-not [string]::IsNullOrWhiteSpace($ZipUrl)) -or
                        $ForceSource.IsPresent

    # Mode 3A: Explicit -LocalPath (directory or .zip file)
    if (-not [string]::IsNullOrWhiteSpace($LocalPath)) {
        $resolvedLocal = (Resolve-Path -LiteralPath $LocalPath -ErrorAction Stop).Path
        if (Test-Path -LiteralPath $resolvedLocal -PathType Container) {
            $resolvedKitRoot = Find-KitRootInDirectory -SearchDir $resolvedLocal
            if (-not $resolvedKitRoot) {
                throw "本地目录中未找到 skills 目录：$resolvedLocal"
            }
            $installMode = "local-dir"
            $effectiveLocalSourcePath = $resolvedKitRoot
            Write-Info "模式：本地目录离线安装 ($resolvedKitRoot)"
        } elseif ($resolvedLocal.EndsWith(".zip", [System.StringComparison]::OrdinalIgnoreCase)) {
            Write-Info "模式：本地 ZIP 离线包解压安装 ($resolvedLocal)"
            $extractDir = Join-Path -Path $tempDir -ChildPath "local-extract"
            Extract-ZipArchiveSafe -ZipFilePath $resolvedLocal -DestinationDir $extractDir
            $resolvedKitRoot = Find-KitRootInDirectory -SearchDir $extractDir
            if (-not $resolvedKitRoot) {
                throw "ZIP 包内未找到有效的 skills 目录：$resolvedLocal"
            }
            $installMode = "local-zip"
            $effectiveLocalSourcePath = $resolvedLocal
        } else {
            throw "-LocalPath 必须是本地文件夹路径或 .zip 文件路径：$resolvedLocal"
        }
    }
    # Mode 3B: Running inside a local checkout without explicit remote override
    elseif ($hasLocalCheckout -and (-not $hasRemoteRequest)) {
        $resolvedKitRoot = $candidateLocalRoot
        $installMode = "local-dir"
        $effectiveLocalSourcePath = $candidateLocalRoot
        Write-Info "检测到当前位于套件目录内，直接从本地目录安装：$resolvedKitRoot"
    }
    # Mode 1 & Mode 2: Remote Git or ZIP download
    else {
        if ([string]::IsNullOrWhiteSpace($effectiveRepoUrl) -and $null -ne $localConfig) {
            $effectiveRepoUrl = [string](Get-ObjectPropertyValue -Obj $localConfig -Name "repoUrl" -Default "")
        }
        if ([string]::IsNullOrWhiteSpace($effectiveBranch)) {
            if ($null -ne $localConfig) {
                $effectiveBranch = [string](Get-ObjectPropertyValue -Obj $localConfig -Name "branch" -Default "main")
            } else {
                $effectiveBranch = "main"
            }
        }
        if ([string]::IsNullOrWhiteSpace($effectiveBranch)) {
            $effectiveBranch = "main"
        }

        if ([string]::IsNullOrWhiteSpace($effectiveZipUrl) -and (Test-IsPlaceholderUrl -Url $effectiveRepoUrl)) {
            throw "尚未配置有效的仓库地址（当前为占位符或空值）。请通过 -RepoUrl 传入真实仓库网址、通过 -ZipUrl 传入压缩包网址，或通过 -LocalPath 指定本地文件夹/ZIP 离线包。"
        }

        $rawCloneUrl = $effectiveRepoUrl.Trim().TrimEnd("/")
        $effectiveRepoUrl = Normalize-RepoUrl -Url $effectiveRepoUrl
        $effectiveSourceType = Detect-SourceType -Url $effectiveRepoUrl -ExplicitType $effectiveSourceType

        if ([string]::IsNullOrWhiteSpace($effectiveZipTemplate)) {
            $effectiveZipTemplate = Get-DefaultZipTemplate -Type $effectiveSourceType
        }

        $gitCmd = Get-Command git -ErrorAction SilentlyContinue
        $gitSucceeded = $false

        # Mode 1: Try git clone first when git is installed and no explicit -ZipUrl override
        if ($null -ne $gitCmd -and [string]::IsNullOrWhiteSpace($effectiveZipUrl) -and (-not [string]::IsNullOrWhiteSpace($rawCloneUrl))) {
            Write-Info "模式 1：检测到本机已安装 Git，正在从仓库拉取 ($rawCloneUrl / 分支: $effectiveBranch)..."
            $cloneDir = Join-Path -Path $tempDir -ChildPath "git-clone"
            New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

            $prevErrorAction = $ErrorActionPreference
            $prevGitPrompt = $env:GIT_TERMINAL_PROMPT
            $gitExitCode = 1
            try {
                $ErrorActionPreference = "Continue"
                $env:GIT_TERMINAL_PROMPT = "0"
                $null = & git clone --depth 1 --branch $effectiveBranch $rawCloneUrl $cloneDir 2>&1
                $gitExitCode = $LASTEXITCODE
            } finally {
                $ErrorActionPreference = $prevErrorAction
                if ($null -eq $prevGitPrompt) {
                    Remove-Item Env:\GIT_TERMINAL_PROMPT -ErrorAction SilentlyContinue
                } else {
                    $env:GIT_TERMINAL_PROMPT = $prevGitPrompt
                }
            }

            if ($gitExitCode -eq 0 -and (Test-Path -LiteralPath $cloneDir)) {
                $foundRoot = Find-KitRootInDirectory -SearchDir $cloneDir
                if ($foundRoot) {
                    $resolvedKitRoot = $foundRoot
                    $installMode = "git"
                    $gitSucceeded = $true
                    Write-Ok "Git 克隆成功。"
                } else {
                    Write-Warn "Git 克隆目录中未找到有效的 skills 目录，正在自动切换为免 Git 的 ZIP 下载模式..."
                }
            } else {
                Write-Warn "Git 克隆未成功（退出码 $gitExitCode，可能是未登录 Git 凭据或分支名称不同），正在自动切换为免 Git 的 ZIP 下载模式..."
            }
        }

        # Mode 2: ZIP download & extract (zero-Git fallback for Windows office users)
        if (-not $gitSucceeded) {
            Write-Info "模式 2：使用免 Git 的 ZIP 直连下载模式..."
            New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
            $zipCandidates = New-Object System.Collections.ArrayList

            if (-not [string]::IsNullOrWhiteSpace($effectiveZipUrl)) {
                [void]$zipCandidates.Add($effectiveZipUrl.Trim())
            } else {
                $templatesToTry = New-Object System.Collections.ArrayList
                if (-not [string]::IsNullOrWhiteSpace($effectiveZipTemplate)) {
                    [void]$templatesToTry.Add($effectiveZipTemplate)
                }
                $fallbackTemplates = @(
                    "{repoUrl}/archive/refs/heads/{branch}.zip",
                    "{repoUrl}/-/archive/{branch}/{repoName}-{branch}.zip",
                    "{repoUrl}/archive/{branch}.zip"
                )
                foreach ($tpl in $fallbackTemplates) {
                    if (-not $templatesToTry.Contains($tpl)) {
                        [void]$templatesToTry.Add($tpl)
                    }
                }
                foreach ($tpl in $templatesToTry) {
                    $candidateUrl = Expand-ZipTemplate -Template $tpl -BaseRepoUrl $effectiveRepoUrl -TargetBranch $effectiveBranch
                    if ((-not [string]::IsNullOrWhiteSpace($candidateUrl)) -and (-not $zipCandidates.Contains($candidateUrl))) {
                        [void]$zipCandidates.Add($candidateUrl)
                    }
                }
            }

            $zipFile = Join-Path -Path $tempDir -ChildPath "kit-download.zip"
            $downloaded = $false
            $lastError = ""

            $prevProgressPref = $ProgressPreference
            try {
                $ProgressPreference = "SilentlyContinue"
                foreach ($url in $zipCandidates) {
                    try {
                        Write-Info "正在尝试下载：$url"
                        Invoke-WebRequest -Uri $url -OutFile $zipFile -UseBasicParsing -TimeoutSec 60
                        if ((Test-Path -LiteralPath $zipFile) -and ((Get-Item -LiteralPath $zipFile).Length -gt 0)) {
                            $downloaded = $true
                            Write-Ok "ZIP 压缩包下载完成。"
                            break
                        }
                    } catch {
                        $lastError = $_.Exception.Message
                        Write-Warn "此地址下载失败，尝试下一个兼容地址... ($lastError)"
                    }
                }
            } finally {
                $ProgressPreference = $prevProgressPref
            }

            if (-not $downloaded) {
                throw "所有 ZIP 下载地址均失败。最后错误：$lastError`n请检查网络/内网访问权限，或使用浏览器下载 ZIP 后通过 -LocalPath 离线安装。"
            }

            $extractDir = Join-Path -Path $tempDir -ChildPath "zip-extract"
            Extract-ZipArchiveSafe -ZipFilePath $zipFile -DestinationDir $extractDir
            $resolvedKitRoot = Find-KitRootInDirectory -SearchDir $extractDir
            if (-not $resolvedKitRoot) {
                throw "下载的 ZIP 中未找到有效的 skills 目录，请确认仓库地址与分支是否正确。"
            }
            $installMode = "zip"
        }
    }

    # Load kit metadata from resolved source
    $kitConfigPath = Join-Path -Path $resolvedKitRoot -ChildPath "kit-source.config.json"
    $kitConfig = Read-JsonFile -Path $kitConfigPath
    $pluginManifestPath = Join-PathParts @($resolvedKitRoot, ".codebuddy-plugin", "plugin.json")
    $pluginManifest = Read-JsonFile -Path $pluginManifestPath

    $kitVersion = "1.0.0"
    if ($null -ne $pluginManifest) {
        $manifestVer = [string](Get-ObjectPropertyValue -Obj $pluginManifest -Name "version" -Default "")
        if (-not [string]::IsNullOrWhiteSpace($manifestVer)) {
            $kitVersion = $manifestVer
        }
    } elseif ($null -ne $kitConfig) {
        $cfgVer = [string](Get-ObjectPropertyValue -Obj $kitConfig -Name "version" -Default "1.0.0")
        if (-not [string]::IsNullOrWhiteSpace($cfgVer)) {
            $kitVersion = $cfgVer
        }
    }

    $declaredSkills = @()
    if ($null -ne $kitConfig) {
        $cfgSkills = Get-ObjectPropertyValue -Obj $kitConfig -Name "skills" -Default $null
        if ($null -ne $cfgSkills) {
            $declaredSkills = @($cfgSkills)
        }
    }
    if ($declaredSkills.Count -eq 0) {
        $declaredSkills = $DefaultSkills
    }

    # Fill metadata defaults from kit config if not specified on CLI
    if ([string]::IsNullOrWhiteSpace($effectiveRepoUrl) -and $null -ne $kitConfig) {
        $effectiveRepoUrl = [string](Get-ObjectPropertyValue -Obj $kitConfig -Name "repoUrl" -Default "")
    }
    if ([string]::IsNullOrWhiteSpace($effectiveBranch)) {
        if ($null -ne $kitConfig) {
            $effectiveBranch = [string](Get-ObjectPropertyValue -Obj $kitConfig -Name "branch" -Default "main")
        } else {
            $effectiveBranch = "main"
        }
    }
    if ([string]::IsNullOrWhiteSpace($effectiveSourceType)) {
        if ($installMode -eq "local-dir" -or $installMode -eq "local-zip") {
            if (-not (Test-IsPlaceholderUrl -Url $effectiveRepoUrl)) {
                $effectiveSourceType = Detect-SourceType -Url $effectiveRepoUrl -ExplicitType ""
            } else {
                $effectiveSourceType = "local"
            }
        } else {
            $effectiveSourceType = Detect-SourceType -Url $effectiveRepoUrl -ExplicitType ""
        }
    }
    if ([string]::IsNullOrWhiteSpace($effectiveZipTemplate)) {
        if ($null -ne $kitConfig) {
            $effectiveZipTemplate = [string](Get-ObjectPropertyValue -Obj $kitConfig -Name "zipUrlTemplate" -Default "")
        }
        if ([string]::IsNullOrWhiteSpace($effectiveZipTemplate)) {
            $effectiveZipTemplate = Get-DefaultZipTemplate -Type $effectiveSourceType
        }
    }

    # Step 1: Install ONLY declared skills to ~/.workbuddy/skills/
    Write-Info "正在安装套件技能到：$skillsTargetRoot"
    if (-not (Test-Path -LiteralPath $skillsTargetRoot)) {
        New-Item -ItemType Directory -Path $skillsTargetRoot -Force | Out-Null
    }

    $installedSkillNames = New-Object System.Collections.ArrayList
    foreach ($skillName in $declaredSkills) {
        $srcSkillDir = Join-PathParts @($resolvedKitRoot, "skills", $skillName)
        $srcSkillMd = Join-Path -Path $srcSkillDir -ChildPath "SKILL.md"
        if (-not (Test-Path -LiteralPath $srcSkillMd)) {
            throw "源包缺少技能文件：$srcSkillMd"
        }
        $dstSkillDir = Join-Path -Path $skillsTargetRoot -ChildPath $skillName
        if (Test-Path -LiteralPath $dstSkillDir) {
            Remove-Item -LiteralPath $dstSkillDir -Recurse -Force
        }
        Copy-Item -LiteralPath $srcSkillDir -Destination $dstSkillDir -Recurse -Force
        [void]$installedSkillNames.Add([string]$skillName)
        Write-Ok "已安装技能：$skillName"
    }

    # Step 2: Copy team templates ONLY if missing (NEVER overwrite user's customized templates)
    $srcTemplatesDir = Join-Path -Path $resolvedKitRoot -ChildPath "team-templates"
    if (-not (Test-Path -LiteralPath $templatesTargetRoot)) {
        New-Item -ItemType Directory -Path $templatesTargetRoot -Force | Out-Null
    }
    if (Test-Path -LiteralPath $srcTemplatesDir) {
        $templateFiles = @(Get-ChildItem -LiteralPath $srcTemplatesDir -File -ErrorAction SilentlyContinue)
        foreach ($tplFile in $templateFiles) {
            $dstTemplate = Join-Path -Path $templatesTargetRoot -ChildPath $tplFile.Name
            if (Test-Path -LiteralPath $dstTemplate) {
                Write-Warn "保留已有团队模板（绝不覆盖）：$($tplFile.Name)"
            } else {
                Copy-Item -LiteralPath $tplFile.FullName -Destination $dstTemplate -Force
                Write-Ok "初始化团队模板：$($tplFile.Name)"
            }
        }
    }

    # Step 3: Optional registration in WorkBuddy local plugin marketplace
    $marketplacePluginDir = ""
    if ($RegisterMarketplace.IsPresent) {
        Write-Info "正在注册到 WorkBuddy 本地插件市场..."
        $marketplacePluginDir = Register-InLocalMarketplace -KitRootDir $resolvedKitRoot -WorkBuddyRootDir $effectiveWorkBuddyDir -PluginManifest $pluginManifest
        Write-Ok "已注册插件到：$marketplacePluginDir"
    } elseif ($null -ne $existingSourceConfig) {
        $prevMarketDir = [string](Get-ObjectPropertyValue -Obj $existingSourceConfig -Name "marketplacePluginDir" -Default "")
        if (-not [string]::IsNullOrWhiteSpace($prevMarketDir)) {
            $marketplacePluginDir = $prevMarketDir
        }
    }

    # Step 4: Save user source config (~/.workbuddy/office-kit-source.json)
    $nowUtc = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    $installedAt = $nowUtc
    if ($null -ne $existingSourceConfig) {
        $prevInstalledAt = [string](Get-ObjectPropertyValue -Obj $existingSourceConfig -Name "installedAt" -Default "")
        if (-not [string]::IsNullOrWhiteSpace($prevInstalledAt)) {
            $installedAt = $prevInstalledAt
        }
    }

    $sourceRecord = [ordered]@{
        schemaVersion        = "1.0.0"
        kitName              = "workbuddy-office-kit"
        installedVersion     = $kitVersion
        sourceType           = $effectiveSourceType
        repoUrl              = $effectiveRepoUrl
        branch               = $effectiveBranch
        zipUrlTemplate       = $effectiveZipTemplate
        zipUrl               = $effectiveZipUrl
        localSourcePath      = $effectiveLocalSourcePath
        installMode          = $installMode
        skillsDir            = $skillsTargetRoot
        templatesDir         = $templatesTargetRoot
        marketplacePluginDir = $marketplacePluginDir
        installedSkills      = @($installedSkillNames)
        installedAt          = $installedAt
        updatedAt            = $nowUtc
    }
    $sourceJson = ($sourceRecord | ConvertTo-Json -Depth 10) + "`n"
    Write-Utf8NoBom -Path $sourceConfigPath -Content $sourceJson

    Write-Host ""
    Write-Host "=====================================================" -ForegroundColor Green
    Write-Host "  安装完成！WorkBuddy 全员办公提效套件 v$kitVersion" -ForegroundColor Green
    Write-Host "=====================================================" -ForegroundColor Green
    Write-Host "  已装技能 ($($installedSkillNames.Count) 个)：$($installedSkillNames -join ', ')"
    Write-Host "  技能目录：$skillsTargetRoot"
    Write-Host "  团队模板目录：$templatesTargetRoot（可按部门习惯自由修改，更新不覆盖）"
    Write-Host "  多源配置文件：$sourceConfigPath"
    if (-not [string]::IsNullOrWhiteSpace($marketplacePluginDir)) {
        Write-Host "  本地插件市场：$marketplacePluginDir"
    }
    Write-Host ""
    Write-Host "  下一步：打开或重启 WorkBuddy，直接对它说：" -ForegroundColor Cyan
    Write-Host "  「帮我整理本周周报」 或 「我想做一个办公任务，先问我几个问题帮我理清」" -ForegroundColor White
    Write-Host ""
    exit 0
} catch {
    Write-Host ""
    Write-Err "安装失败：$($_.Exception.Message)"
    Write-Host ""
    exit 1
} finally {
    if (Test-Path -LiteralPath $tempDir) {
        Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
