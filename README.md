# WorkBuddy 全员办公提效套件（workbuddy-office-kit）

面向全员 Windows 办公同事（零 Git、零命令行背景）的 **WorkBuddy 办公技能套件与标准插件包**。覆盖日常高频办公全流程（微信/企业微信、Office/WPS、飞书/钉钉/云文档），坚持 **“不与 WorkBuddy 内置底层工具重复造轮子 + 强安全护栏 + 多源仓库无缝迁移”** 原则。

- 👩‍💼 **给普通同事直接看**：[30 秒零门槛上手指南（ONBOARDING_FOR_COLLEAGUES.md）](./ONBOARDING_FOR_COLLEAGUES.md)
- 🤖 **给 WorkBuddy 自动装载用**：[AI 自动装载协议（INSTALL_FOR_AI.md）](./INSTALL_FOR_AI.md)
- 🎨 **团队定制规范模板**：[team-templates/README.md](./team-templates/README.md)
- 📘 **工程与协作文档**：[决策记录](./docs/决策记录.md) · [开发文档记录](./docs/开发文档记录.md) · [开发与部署踩坑记录](./docs/开发与部署踩坑记录.md)

---

## 一、6 大核心办公技能

| 技能目录名 | 定位 | 核心能力与原生工具衔接 |
|---|---|---|
| `office-ask-guide` | 小白提问引导助手 | 先用 2~3 个白话选择题理清模糊需求（目标/受众/输入/格式），自动路由到其余业务技能 |
| `office-writing-suite` | 办公写作与汇报套装 | 周报/日报、会议纪要与行动项、邮件/通知润色；内置去 AI 味黑名单词库与企微/微信/飞书/钉钉/Word 多平台零配置粘贴即用排版；衔接 `workbuddy-office-routing` / `workbuddy-local-office-edit` |
| `office-excel-analyst` | 表格清洗与数据分析 | 多表合并、去重、核对差异、输出统计口径与异常清单、提炼管理层 3 条核心结论；衔接 `workbuddy-sheetagent` / `workbuddy-local-office-edit` |
| `office-ppt-storyteller` | PPT 与可视化汇报 | SCQA/金字塔结论先行 + 一页一核心观点，输出 PPT 大纲、逐页文案、视觉排版建议与演讲备注；衔接 `workbuddy-office-routing` / `workbuddy-html` |
| `office-file-batch` | 办公文件批处理与比对 | 批量规范重命名、自动归档、多文档汇总建表、两版合同/文档逐条找不同与风险提示；读取 PDF 衔接 `workbuddy-pdf` |
| `office-kit-manager` | 套件管理与一键更新 | 支持自然语言查看已装技能、检查更新、切换公网/公司内网仓库源、定位与保护团队自定义模板 |

---

## 二、仓库目录结构（双标准兼容）

本仓库同时满足 **WorkBuddy Agent Plugins 1.0.0 + `ai.workbuddy` 插件规范**（通过官方 `validate_plugin.py` 0 Error 校验）与 **标准 `skills/<skill-name>/SKILL.md` 技能目录结构**：

```text
workbuddy-office-kit/
├── .codebuddy-plugin/
│   └── plugin.json                  # Agent Plugins 1.0.0 + ai.workbuddy 插件清单
├── ai.workbuddy/
│   └── assets/icon.svg              # 插件市场纯矢量图标
├── kit-source.config.json           # 多源仓库配置（支持 GitHub / GitLab / Gitea / 内网仓库）
├── skills/                          # 6 个核心办公技能（每个均含 SKILL.md + references/）
│   ├── office-ask-guide/
│   ├── office-writing-suite/
│   ├── office-excel-analyst/
│   ├── office-ppt-storyteller/
│   ├── office-file-batch/
│   └── office-kit-manager/
├── team-templates/                  # 团队模板占位槽位（首次安装复制到本机，更新绝不覆盖）
│   ├── README.md
│   ├── weekly-report.template.md
│   ├── meeting-notes.template.md
│   ├── brand-style.template.md
│   └── glossary.template.md
├── scripts/
│   ├── install.ps1                  # Windows PS 5.1 安装脚本（Git / 免 Git ZIP / 本地离线三合一）
│   ├── update.ps1                   # 一键更新、检查状态与仓库源切换脚本
│   └── validate-kit.ps1             # 仓库质量、PS 5.1 语法与安全红线校验脚本
├── 一键安装.bat                      # 纯小白双击安装入口
├── 一键更新.bat                      # 纯小白双击更新入口
├── INSTALL_FOR_AI.md                # WorkBuddy 对话框直装协议
├── ONBOARDING_FOR_COLLEAGUES.md     # 同事 30 秒上手卡片指南
├── README.md                        # 管理员与维护者文档（本文件）
└── docs/
    ├── 决策记录.md
    ├── 开发文档记录.md
    └── 开发与部署踩坑记录.md
```

---

## 三、3 种零门槛分发与安装方式

### 方式 1：WorkBuddy 对话框一句话直装（推荐全员推广）
管理员把仓库发布后，只需把 [ONBOARDING_FOR_COLLEAGUES.md](./ONBOARDING_FOR_COLLEAGUES.md) 和你的真实仓库网址发给同事，同事在 WorkBuddy 对话框发送：
> `帮我从 https://github.com/moonlight328/workbuddy-office-kit 安装办公技能套件，请严格按仓库里的 INSTALL_FOR_AI.md 步骤执行。`

### 方式 2：Windows 一键脚本（兼容无 Git 电脑 + 离线 ZIP）
- **小白双击**：解压仓库压缩包后，直接双击 `一键安装.bat` / `一键更新.bat`。
- **PowerShell 命令行（100% 兼容 Windows PowerShell 5.1）**：

```powershell
# 1) 本地目录直接安装（在仓库根目录下运行）
.\scripts\install.ps1

# 2) 从公网 GitHub 在线安装（本机无 Git 时自动回退 ZIP 下载）
.\scripts\install.ps1 -RepoUrl "https://github.com/moonlight328/workbuddy-office-kit"

# 3) 从公司内部 GitLab / Gitea / 自研类 GitHub 仓库安装
.\scripts\install.ps1 -RepoUrl "https://git.company.internal/office/workbuddy-office-kit" -SourceType gitlab -Branch main

# 4) 从任意内网直连 ZIP 地址安装
.\scripts\install.ps1 -ZipUrl "https://files.company.internal/kits/workbuddy-office-kit-latest.zip"

# 5) 离线 ZIP 或离线目录安装（无外网环境）
.\scripts\install.ps1 -LocalPath "D:\Downloads\workbuddy-office-kit.zip"

# 6) 安装技能的同时注册到 WorkBuddy 本地插件市场
.\scripts\install.ps1 -RegisterMarketplace
```

- **日常更新、自检与换源**：

```powershell
# 只检查当前已装版本、6 个技能与模板状态（不做任何改动）
.\scripts\update.ps1 -CheckOnly

# 按本机 ~/.workbuddy/office-kit-source.json 记录的源一键更新（保护用户自定义模板）
.\scripts\update.ps1

# 一键将更新源从 GitHub 切换到公司内网仓库并立即同步
.\scripts\update.ps1 -RepoUrl "https://git.company.internal/office/workbuddy-office-kit" -SourceType gitlab
```

### 方式 3：WorkBuddy 插件市场注册
运行 `.\scripts\install.ps1 -RegisterMarketplace`，或使用 WorkBuddy 内置 `register_plugin.py` 将本目录注册至：
`~/.workbuddy/plugins/marketplaces/workbuddy-plugins-local/workbuddy-office-kit/`。

---

## 四、管理员多源发布与内网迁移指南

本套件全链路**不写死 `github.com`**，实现“今天发 GitHub 公网、明天无痛迁公司内网”：

1. **首次发布到你自己的仓库**（GitHub 或内网 Git 均可）：
   - 编辑根目录 [`kit-source.config.json`](./kit-source.config.json)，将 `repoUrl` 改为你的真实仓库地址，按平台设置 `sourceType`（`github` / `gitlab` / `gitea` / `generic-git`）和 `branch`（默认 `main`）。
   - 若公司内部仓库使用特殊压缩包下载路径，修改 `zipUrlTemplate` 即可（支持 `{repoUrl}`、`{branch}`、`{repoName}` 占位符）。
2. **发布前执行一键质量与合规校验**：
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\validate-kit.ps1
   ```
   校验项涵盖：核心文件完整性、`plugin.json` 封闭规范、6 个 `SKILL.md` frontmatter、PowerShell 5.1 语法解析与 PS7+ 禁语扫描、敏感信息/二进制多媒体红线扫描，以及本机 WorkBuddy 官方 `validate_plugin.py` 联动复检。
3. **版本升级提醒**：
   - 更新技能后，同步递增 `.codebuddy-plugin/plugin.json` 与 `kit-source.config.json` 中的 `version`（例如 `1.0.0` → `1.1.0`），客户端与更新脚本即可清晰识别新版本。
4. **团队模板共建**：
   - 管理员可直接完善仓库内 `team-templates/` 作为团队初始模板；同事本机首次安装后会复制到 `~/.workbuddy/office-kit-templates/`，之后同事个人的本地定制**永不被更新覆盖**。

---

## 五、强制安全护栏

- **绝不覆盖原文件**：文档、表格、PPT 与批处理一律生成副本或带日期后缀的新文件/新目录。
- **批量操作强制二次确认**：涉及超过 1 个文件的重命名、移动、归档或汇总，必须先展示“原路径 → 目标路径”对照表，等待用户明确回复“确认”后方可执行。
- **防敏感信息外泄**：6 大技能均内嵌敏感数据检测提醒（身份证号、银行卡、薪资、密码/API Key、客户隐私、未公开财报），且本仓库与校验脚本严禁提交任何真实密钥、公司机密或二进制多媒体文件。
