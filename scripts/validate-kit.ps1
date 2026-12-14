<#
.SYNOPSIS
    WorkBuddy 全员办公提效套件（workbuddy-office-kit）独立质量校验脚本。

.DESCRIPTION
    100% 兼容 Windows PowerShell 5.1。校验内容包括：
    1) 必备文件与目录完整性；
    2) .codebuddy-plugin/plugin.json 是否严格符合 Agent Plugins 1.0.0 + ai.workbuddy 封闭字段规范；
    3) kit-source.config.json 字段与 6 个技能清单完整性；
    4) 6 个 skills/<name>/SKILL.md 存在性、YAML frontmatter 完整性（name=目录名、非空 description、无待办占位）；
    5) 所有 .ps1 脚本的 Windows PowerShell 5.1 语法解析与 PS7+ 禁语静态扫描；
    6) 敏感信息硬编码与二进制多媒体文件红线扫描；
    7) 如本机已安装 WorkBuddy 内置 validate_plugin.py 且存在 python，可选联动复检。

.EXAMPLE
    .\scripts\validate-kit.ps1
#>

[CmdletBinding()]
param(
    [string]$KitRoot = "",
    [switch]$SkipOfficialValidator
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

try {
    [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
} catch {
}

$scriptDir = Split-Path -Path $MyInvocation.MyCommand.Path -Parent
if ([string]::IsNullOrWhiteSpace($KitRoot)) {
    $KitRoot = Split-Path -Path $scriptDir -Parent
}
$KitRoot = (Resolve-Path -LiteralPath $KitRoot).Path

$Errors = New-Object System.Collections.ArrayList
$Warnings = New-Object System.Collections.ArrayList

function Add-Error {
    param([string]$Message)
    [void]$Errors.Add($Message)
    Write-Host "  [FAIL] $Message" -ForegroundColor Red
}

function Add-Warning {
    param([string]$Message)
    [void]$Warnings.Add($Message)
    Write-Host "  [WARN] $Message" -ForegroundColor Yellow
}

function Write-Pass {
    param([string]$Message)
    Write-Host "  [PASS] $Message" -ForegroundColor Green
}

function Join-PathParts {
    param([string[]]$Parts)
    $result = $Parts[0]
    for ($i = 1; $i -lt $Parts.Length; $i++) {
        $result = Join-Path -Path $result -ChildPath $Parts[$i]
    }
    return $result
}

function Read-Utf8Text {
    param([string]$Path)
    return [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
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

Write-Host ""
Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "  WorkBuddy Office Kit 完整性与合规性校验" -ForegroundColor Cyan
Write-Host "  校验目录：$KitRoot" -ForegroundColor Cyan
Write-Host "=====================================================" -ForegroundColor Cyan

# 1. Check required files
Write-Host "`n[1/6] 检查核心文件与目录结构..." -ForegroundColor White
$requiredFiles = @(
    ".codebuddy-plugin\plugin.json",
    "ai.workbuddy\assets\icon.svg",
    "kit-source.config.json",
    "scripts\install.ps1",
    "scripts\update.ps1",
    "scripts\validate-kit.ps1",
    "一键安装.bat",
    "一键更新.bat",
    "team-templates\README.md",
    "team-templates\weekly-report.template.md",
    "team-templates\meeting-notes.template.md",
    "team-templates\brand-style.template.md",
    "team-templates\glossary.template.md",
    "INSTALL_FOR_AI.md",
    "ONBOARDING_FOR_COLLEAGUES.md",
    "README.md",
    ".gitignore",
    "docs\决策记录.md",
    "docs\开发文档记录.md",
    "docs\开发与部署踩坑记录.md"
)

$missingCore = 0
foreach ($rel in $requiredFiles) {
    $full = Join-Path -Path $KitRoot -ChildPath $rel
    if (-not (Test-Path -LiteralPath $full)) {
        Add-Error "缺少必备文件：$rel"
        $missingCore++
    }
}
if ($missingCore -eq 0) {
    Write-Pass "全部 $($requiredFiles.Count) 个核心文件均已就位。"
}

# Forbidden mcp.json for this zero-MCP kit
if ((Test-Path -LiteralPath (Join-Path -Path $KitRoot -ChildPath "mcp.json")) -or
    (Test-Path -LiteralPath (Join-Path -Path $KitRoot -ChildPath ".mcp.json"))) {
    Add-Error "本套件无 MCP 连接器，不应存在 mcp.json 或 .mcp.json。"
}

# 2. Check plugin.json
Write-Host "`n[2/6] 校验 .codebuddy-plugin/plugin.json 规范..." -ForegroundColor White
$pluginJsonPath = Join-PathParts @($KitRoot, ".codebuddy-plugin", "plugin.json")
if (Test-Path -LiteralPath $pluginJsonPath) {
    try {
        $pluginRaw = Read-Utf8Text -Path $pluginJsonPath
        $plugin = $pluginRaw | ConvertFrom-Json

        $allowedTop = @('$schema', 'name', 'version', 'description', 'author', 'homepage', 'repository', 'license', 'keywords', 'extensions')
        foreach ($prop in $plugin.PSObject.Properties) {
            if ($allowedTop -notcontains $prop.Name) {
                Add-Error "plugin.json 包含不允许的顶层字段：$($prop.Name)"
            }
        }

        if ($plugin.'$schema' -ne "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json") {
            Add-Error "plugin.json 的 `$schema 不符合 Agent Plugins 1.0.0 规范。"
        }
        if ($plugin.name -ne "workbuddy-office-kit") {
            Add-Error "plugin.json 的 name 必须为 workbuddy-office-kit，当前为：$($plugin.name)"
        }
        $dirName = Split-Path -Path $KitRoot -Leaf
        if ($plugin.name -ne $dirName) {
            Add-Warning "plugin.json 的 name ($($plugin.name)) 与当前目录名 ($dirName) 不一致。"
        }
        if ($plugin.version -notmatch '^\d+\.\d+\.\d+([-+][0-9A-Za-z.-]+)?$') {
            Add-Error "plugin.json 的 version 不是有效的语义化版本号：$($plugin.version)"
        }
        if ([string]::IsNullOrWhiteSpace([string]$plugin.description)) {
            Add-Error "plugin.json 的 description 不能为空。"
        }

        $extRoot = Get-ObjectPropertyValue -Obj $plugin -Name "extensions" -Default $null
        $wbExt = Get-ObjectPropertyValue -Obj $extRoot -Name "ai.workbuddy" -Default $null
        if ($null -eq $wbExt) {
            Add-Error "plugin.json 缺少 extensions['ai.workbuddy']。"
        } else {
            $allowedExt = @('schemaVersion', 'display', 'auth', 'setup', 'policy', 'connectors')
            foreach ($prop in $wbExt.PSObject.Properties) {
                if ($allowedExt -notcontains $prop.Name) {
                    Add-Error "extensions['ai.workbuddy'] 包含表外字段：$($prop.Name)"
                }
            }
            if ($null -ne $wbExt.PSObject.Properties['connectors']) {
                Add-Error "无 MCP 连接器时不应在 extensions['ai.workbuddy'] 中声明 connectors。"
            }
            if ((Get-ObjectPropertyValue -Obj $wbExt -Name "schemaVersion" -Default "") -ne "1.0.0") {
                Add-Error "extensions['ai.workbuddy'].schemaVersion 必须为 1.0.0。"
            }
            $display = Get-ObjectPropertyValue -Obj $wbExt -Name "display" -Default $null
            if ($null -eq $display) {
                Add-Error "extensions['ai.workbuddy'].display 为必填项。"
            } else {
                $allowedDisplay = @('displayName', 'description')
                foreach ($prop in $display.PSObject.Properties) {
                    if ($allowedDisplay -notcontains $prop.Name) {
                        Add-Error "extensions['ai.workbuddy'].display 包含表外字段：$($prop.Name)"
                    }
                }
                $displayName = Get-ObjectPropertyValue -Obj $display -Name "displayName" -Default $null
                $zhName = [string](Get-ObjectPropertyValue -Obj $displayName -Name "zh" -Default "")
                $enName = [string](Get-ObjectPropertyValue -Obj $displayName -Name "en" -Default "")
                if ([string]::IsNullOrWhiteSpace($zhName) -or [string]::IsNullOrWhiteSpace($enName)) {
                    Add-Error "extensions['ai.workbuddy'].display.displayName 必须包含非空的 zh 与 en 字段。"
                }
            }
        }
        $todoTag = "[" + "TODO"
        if ($pluginRaw.IndexOf($todoTag, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
            Add-Error "plugin.json 中仍存在未清理的占位标记。"
        }
        Write-Pass "plugin.json 校验检查完成。"
    } catch {
        Add-Error "plugin.json JSON 解析失败：$($_.Exception.Message)"
    }
}

# 3. Check kit-source.config.json & 6 skills
Write-Host "`n[3/6] 校验 kit-source.config.json 与 6 个核心技能..." -ForegroundColor White
$expectedSkills = @(
    "office-ask-guide",
    "office-writing-suite",
    "office-excel-analyst",
    "office-ppt-storyteller",
    "office-file-batch",
    "office-kit-manager"
)

$sourceCfgPath = Join-Path -Path $KitRoot -ChildPath "kit-source.config.json"
if (Test-Path -LiteralPath $sourceCfgPath) {
    try {
        $srcCfg = (Read-Utf8Text -Path $sourceCfgPath) | ConvertFrom-Json
        $reqFields = @("schemaVersion", "kitName", "version", "sourceType", "repoUrl", "branch", "zipUrlTemplate", "skills", "templatesDir")
        foreach ($field in $reqFields) {
            if ($null -eq $srcCfg.PSObject.Properties[$field]) {
                Add-Error "kit-source.config.json 缺少必备字段：$field"
            }
        }
        $cfgSkills = @($srcCfg.skills)
        foreach ($sk in $expectedSkills) {
            if ($cfgSkills -notcontains $sk) {
                Add-Error "kit-source.config.json 的 skills 数组缺少技能：$sk"
            }
        }
        Write-Pass "kit-source.config.json 字段结构完整。"
    } catch {
        Add-Error "kit-source.config.json 解析失败：$($_.Exception.Message)"
    }
}

$todoMarker = "[" + "TODO"
foreach ($skillName in $expectedSkills) {
    $skillMd = Join-PathParts @($KitRoot, "skills", $skillName, "SKILL.md")
    if (-not (Test-Path -LiteralPath $skillMd)) {
        Add-Error "缺少技能定义文件：skills/$skillName/SKILL.md"
        continue
    }
    $text = Read-Utf8Text -Path $skillMd
    $fmMatch = [regex]::Match($text, '(?s)^---\r?\n(.*?)\r?\n---')
    if (-not $fmMatch.Success) {
        Add-Error "skills/$skillName/SKILL.md 缺少合法的 YAML frontmatter (--- ... ---)。"
        continue
    }
    $fm = $fmMatch.Groups[1].Value
    $nameMatch = [regex]::Match($fm, '(?m)^name:\s*(\S+)')
    if (-not $nameMatch.Success) {
        Add-Error "skills/$skillName/SKILL.md 的 frontmatter 缺少 name 字段。"
    } elseif ($nameMatch.Groups[1].Value.Trim() -ne $skillName) {
        Add-Error "skills/$skillName/SKILL.md 的 name ($($nameMatch.Groups[1].Value)) 与目录名 ($skillName) 不一致。"
    }
    if (-not [regex]::IsMatch($fm, '(?m)^description:\s*\S')) {
        Add-Error "skills/$skillName/SKILL.md 的 frontmatter 缺少非空 description。"
    }
    if ($text.IndexOf($todoMarker, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
        Add-Error "skills/$skillName/SKILL.md 中包含未完成的占位符。"
    }
    Write-Pass "技能就绪：$skillName"
}

# 4. PowerShell 5.1 syntax & PS7+ operator static check
Write-Host "`n[4/6] 校验所有 .ps1 脚本的 PowerShell 5.1 语法兼容性..." -ForegroundColor White
$psFiles = @(Get-ChildItem -LiteralPath (Join-Path -Path $KitRoot -ChildPath "scripts") -Filter "*.ps1" -File -ErrorAction SilentlyContinue)
foreach ($psFile in $psFiles) {
    $tokens = $null
    $parseErrors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($psFile.FullName, [ref]$tokens, [ref]$parseErrors)
    if ($null -ne $parseErrors -and @($parseErrors).Count -gt 0) {
        foreach ($err in $parseErrors) {
            Add-Error "PS 5.1 语法错误 [$($psFile.Name):$($err.Extent.StartLineNumber)]：$($err.Message)"
        }
    } else {
        # Static token scan for PS 7+ only operators (excluding comments and string literals)
        $forbiddenOps = @("&&", "||", "??", "??=")
        $foundForbidden = $false
        foreach ($tok in $tokens) {
            $kindName = $tok.Kind.ToString()
            if ($kindName -eq "Comment" -or $kindName -like "*String*") {
                continue
            }
            if ($forbiddenOps -contains $tok.Text) {
                Add-Error "检测到 PS7+ 专属运算符 '$($tok.Text)' [$($psFile.Name):$($tok.Extent.StartLineNumber)]"
                $foundForbidden = $true
            }
        }
        if (-not $foundForbidden) {
            Write-Pass "PS 5.1 语法与兼容性通过：$($psFile.Name)"
        }
    }
}

# 5. Security & binary multimedia guardrail scan
Write-Host "`n[5/6] 执行防敏感信息硬编码与多媒体红线扫描..." -ForegroundColor White
$secretPatterns = @(
    @{ Name = "GitHub Personal Token"; Regex = 'ghp_[A-Za-z0-9]{20,}' },
    @{ Name = "GitHub Fine-grained Token"; Regex = 'github_pat_[A-Za-z0-9_]{20,}' },
    @{ Name = "OpenAI-style API Key"; Regex = 'sk-[A-Za-z0-9]{20,}' },
    @{ Name = "AWS Access Key"; Regex = 'AKIA[0-9A-Z]{16}' },
    @{ Name = "Private Key Header"; Regex = '-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----' }
)
$binaryExts = @(".png", ".jpg", ".jpeg", ".gif", ".webp", ".bmp", ".ico", ".mp3", ".wav", ".m4a", ".mp4", ".mov", ".avi", ".mkv", ".psd")

$allFiles = @(Get-ChildItem -LiteralPath $KitRoot -Recurse -File -Force -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' -and $_.FullName -notmatch '[\\/]\.agents[\\/]' })

$secretHits = 0
$binaryHits = 0
foreach ($f in $allFiles) {
    $ext = $f.Extension.ToLowerInvariant()
    if ($binaryExts -contains $ext) {
        Add-Error "检测到禁止提交的二进制多媒体文件：$($f.FullName)"
        $binaryHits++
        continue
    }
    if ($f.FullName -eq $MyInvocation.MyCommand.Path) {
        continue
    }
    if ($ext -in @(".md", ".json", ".ps1", ".bat", ".svg", ".txt", ".yml", ".yaml", "")) {
        $content = Read-Utf8Text -Path $f.FullName
        foreach ($pat in $secretPatterns) {
            if ([regex]::IsMatch($content, $pat.Regex)) {
                Add-Error "疑似硬编码敏感信息 ($($pat.Name))：$($f.FullName)"
                $secretHits++
            }
        }
    }
}
if ($secretHits -eq 0 -and $binaryHits -eq 0) {
    Write-Pass "安全红线扫描通过：0 敏感信息硬编码，0 二进制多媒体文件。"
}

# 6. Optional WorkBuddy official validate_plugin.py check
Write-Host "`n[6/6] 检查 WorkBuddy 官方 validate_plugin.py 联动校验..." -ForegroundColor White
if (-not $SkipOfficialValidator.IsPresent) {
    $pythonCmd = Get-Command python -ErrorAction SilentlyContinue
    $officialValidator = $null
    $wbVersionsRoot = Join-PathParts @($env:LOCALAPPDATA, "Programs", "WorkBuddy", "versions")
    if (Test-Path -LiteralPath $wbVersionsRoot) {
        $foundValidators = @(Get-ChildItem -LiteralPath $wbVersionsRoot -Filter "validate_plugin.py" -Recurse -File -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending)
        if ($foundValidators.Count -gt 0) {
            $officialValidator = $foundValidators[0].FullName
        }
    }

    if ($null -ne $pythonCmd -and (-not [string]::IsNullOrWhiteSpace($officialValidator))) {
        Write-Host "  正在运行官方校验脚本：$officialValidator" -ForegroundColor DarkGray
        $prevPyEnc = $env:PYTHONIOENCODING
        $env:PYTHONIOENCODING = "utf-8"
        try {
            $valOutput = & python $officialValidator $KitRoot 2>&1
            $valExit = $LASTEXITCODE
        } finally {
            $env:PYTHONIOENCODING = $prevPyEnc
        }
        foreach ($line in $valOutput) {
            Write-Host "    $line"
        }
        if ($valExit -eq 0) {
            Write-Pass "官方 validate_plugin.py 校验通过（0 Error）。"
        } else {
            Add-Error "官方 validate_plugin.py 校验失败（退出码 $valExit）。"
        }
    } else {
        Add-Warning "未检测到本机 Python 或 WorkBuddy 官方 validate_plugin.py，已跳过联动校验（本地自检已完成）。"
    }
} else {
    Write-Host "  已按参数跳过官方 validate_plugin.py 联动校验。" -ForegroundColor DarkGray
}

# Final report
Write-Host ""
Write-Host "=====================================================" -ForegroundColor Cyan
if ($Errors.Count -eq 0) {
    Write-Host "  校验结果：全部通过！错误 0，警告 $($Warnings.Count)" -ForegroundColor Green
    Write-Host "=====================================================" -ForegroundColor Cyan
    exit 0
} else {
    Write-Host "  校验结果：未通过！错误 $($Errors.Count)，警告 $($Warnings.Count)" -ForegroundColor Red
    Write-Host "=====================================================" -ForegroundColor Cyan
    exit 1
}
