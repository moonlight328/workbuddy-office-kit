---
name: office-kit-manager
description: WorkBuddy 办公技能套件（workbuddy-office-kit）的本地管理、检查更新、多仓库源切换、离线 ZIP 导入与团队模板管家。当用户说“查看已装的办公技能”“看看有没有技能更新”“更新办公技能包”“切换到公司内网仓库地址”“改一下套件下载源”“用离线压缩包/ZIP更新技能”“查看我的团队模板在哪里”“团队模板会被更新覆盖吗”时使用。严格对齐 kit-source.config.json、~/.workbuddy/office-kit-source.json 与 scripts/update.ps1 协议，不写死任何单一公网托管域名，支持 GitHub 公网、内网类 GitHub 仓库与离线 ZIP 导入，且更新时绝不覆盖用户本地自定义团队模板。
---

# 办公套件管家（office-kit-manager）

让非技术背景的办公同事也能用**纯自然语言**完成“看已装技能 / 检查更新 / 切换内网仓库或离线导入 / 管理团队模板”，无需记忆 Git 或命令行。

## 一、核心文件与协议约定（必须严格对齐）

所有状态读写与脚本调用均遵循套件统一协议（字段详情见 [multi-source-guide.md](references/multi-source-guide.md)）：

1. **用户本机源配置**：`~/.workbuddy/office-kit-source.json`（Windows 下对应 `%USERPROFILE%\.workbuddy\office-kit-source.json`）。
   - 核心字段：`schemaVersion`、`kitName`（`"workbuddy-office-kit"`）、`installedVersion`、`sourceType`（`"github" | "gitlab" | "gitea" | "generic-git" | "local"`）、`repoUrl`、`branch`、`zipUrl`（直连 ZIP 覆盖地址）、`zipUrlTemplate`、`localSourcePath`、`installMode`（`"git" | "zip" | "local-dir" | "local-zip"`）、`skillsDir`、`templatesDir`、`marketplacePluginDir`、`installedSkills`、`installedAt`、`updatedAt`。
2. **仓库根配置**：`kit-source.config.json`。
   - 核心字段：`schemaVersion`、`kitName`、`version`、`sourceType`、`repoUrl`、`branch`、`zipUrlTemplate`、`fallbackZipUrlTemplates`、`skills`（6 个技能目录名数组）、`templatesDir`（`"team-templates"`）。
3. **本机三大目录**：
   - **技能安装目录**：`~/.workbuddy/skills/<skill-name>/`（本套件**仅管理自身声明的 6 个技能**，不动用户其它个人或内置技能）。
   - **用户自定义团队模板目录**：`~/.workbuddy/office-kit-templates/`（含 `weekly-report.template.md`、`meeting-notes.template.md`、`brand-style.template.md`、`glossary.template.md`）。
   - **可选本地插件市场目录**：`~/.workbuddy/plugins/marketplaces/workbuddy-plugins-local/workbuddy-office-kit/`。
4. **更新脚本**：仓库内的 `scripts/update.ps1`（与 `scripts/install.ps1` 保持参数一致），支持参数：
   - `-RepoUrl`、`-Branch`、`-SourceType`、`-ZipUrl`（直连 ZIP 地址覆盖）、`-ZipUrlTemplate`、`-LocalPath`、`-RegisterMarketplace`、`-WorkBuddyDir`，以及 `update.ps1` 专属 `-CheckOnly`。

## 二、强制安全护栏（红线）

1. **绝不覆盖用户团队模板**：
   - 更新技能时，**严禁覆盖** `~/.workbuddy/office-kit-templates/` 下用户已修改的任何模板文件；仅当某个默认模板在本机缺失时，才可从新包 `team-templates/` 补齐缺失项。
2. **不写死仓库地址 & 严禁凭据落盘**：
   - 任何时候都从 `~/.workbuddy/office-kit-source.json` 或仓库 `kit-source.config.json` 读取当前源配置，不硬编码单一托管平台地址。
   - **严禁**在配置 JSON、脚本参数说明或对话记录中保存或回显任何账号密码、API Key、Personal Access Token（如发现用户粘贴的 URL 带有 `https://user:token@...`，立即提示去掉凭据后再使用，或改用凭据管理器 / 离线 ZIP）。
3. **变更前先展示预览并等用户确认**：
   - 真正覆写本地 6 个技能文件或修改 `~/.workbuddy/office-kit-source.json` 前，先向用户汇报“当前版本/源 → 目标版本/源”以及“受影响的 6 个技能（模板保留不动）”，经用户回复**“确认”**后再执行更新。
4. **绝不静默删除非本套件技能**：`~/.workbuddy/skills/` 下的其他技能目录一律只读不碰。

## 三、四大高频自然语言操作 SOP

### 1. 查看已装技能（小白问：“我装了哪些办公技能？”）
1. 读取 `~/.workbuddy/office-kit-source.json`（若不存在，检查 `~/.workbuddy/skills/` 下已存在的本套件目录与当前仓库 `kit-source.config.json`）。
2. 用通俗卡片清单展示：
   - 套件当前版本（`installedVersion`）、安装模式（`installMode`）、当前仓库源（`sourceType` + `repoUrl` + `branch`）、最近更新时间（`updatedAt`）；
   - 6 个核心技能的状态（✅ 已安装 / ⚠️ 缺失）及“一句话怎么用”：
     1. `office-ask-guide`：不知道怎么提需求时，先用选择题帮你理清思路
     2. `office-writing-suite`：写周报、会议纪要、通知邮件（去 AI 味 + 适配企微/飞书/钉钉/Word）
     3. `office-excel-analyst`：表格清洗、多表对账、出统计口径与 3 条老板结论
     4. `office-ppt-storyteller`：零散材料变成结论先行的 PPT 大纲与演讲备注
     5. `office-file-batch`：批量改名、归档整理、多文档建表、两版合同找不同
     6. `office-kit-manager`：查技能、检查更新、切公司内网源、看团队模板

### 2. 检查更新与执行更新（小白问：“检查更新 / 帮我升级办公技能包”）
1. **只读检查（无需确认即可先查）**：
   - **有本地仓库副本（含 `scripts/update.ps1`）**：运行只读预检：
     `powershell -NoProfile -ExecutionPolicy Bypass -File "<仓库路径>\scripts\update.ps1" -CheckOnly`
   - **无本地仓库副本（无 `update.ps1`，对话框直装后常见情况）**：读取 `~/.workbuddy/office-kit-source.json` 中的 `repoUrl` / `branch` / `sourceType` / `zipUrl` / `zipUrlTemplate` / `localSourcePath`，直接拉取远端（或本地离线包中的）`kit-source.config.json` 对比 `version` 与本机 `installedVersion`。
2. **向用户汇报检查结果**：说明当前版本 vs 最新版本、更新来源、以及**“仅更新 6 个技能，您的团队模板目录 `~/.workbuddy/office-kit-templates/` 不会受影响”**。
3. **经用户回复“确认”后执行更新**：
   - **分支 A（本地有 `scripts/update.ps1`）**：直接调用 `scripts/update.ps1` 并传入对应参数（无 Git 电脑自动回退 ZIP 下载解压，支持 GitHub 公网、内网 GitLab/Gitea/通用 Git，或 `-LocalPath` 指定离线 ZIP/解压目录）；
   - **分支 B（无本地 `scripts/update.ps1`，对话框直装场景）**：按 `INSTALL_FOR_AI.md` §三（方式 A/B）从 `~/.workbuddy/office-kit-source.json` 记录的源重新拉取刷新：
     1. 若为远程仓库，通过 `git clone --depth 1` 或 ZIP 下载解压（优先 `zipUrl`，其次 `zipUrlTemplate` 及回退模板）获取到临时目录 `$env:TEMP\wb-office-kit-stage`；若为本地离线源（`localSourcePath`），直接使用该 `.zip` 或目录；
     2. 调用临时目录内的 `scripts/install.ps1`（传入原配置的 `-RepoUrl`、`-Branch`、`-SourceType`、`-ZipUrl`、`-ZipUrlTemplate` 或 `-LocalPath`；若 `marketplacePluginDir` 已存在则追加 `-RegisterMarketplace`）；若受限无法运行 `.ps1`，按 `INSTALL_FOR_AI.md` §三方式 B 仅复制 6 个 `skills/<name>/`、仅补缺模板（绝不覆盖已有模板）并刷新 `~/.workbuddy/office-kit-source.json`；
     3. 清理临时目录 `$env:TEMP\wb-office-kit-stage`（严禁删除用户本地原始 ZIP 或目录）。
   - 更新后核对 `~/.workbuddy/office-kit-source.json` 的 `installedVersion` 与 `updatedAt` 已同步刷新。

### 3. 切换公司内网仓库地址 / 离线 ZIP 导入（小白问：“换成公司内网 Git / 用这个 ZIP 包更新”）
1. 解析用户意图与目标信息（详细推导规则见 [multi-source-guide.md](references/multi-source-guide.md)）：
   - **在线仓库切换**：确认新仓库 URL（`-RepoUrl`）、分支（`-Branch`，默认 `main`）、平台类型（`-SourceType`：`github` / `gitlab` / `gitea` / `generic-git`），以及可选直连 ZIP（`-ZipUrl`）或模板（`-ZipUrlTemplate`）；
   - **离线导入**：用户给出本地 `.zip` 文件或解压后的文件夹路径（`-LocalPath`），自动切换 `sourceType` 为 `local`（无需联网与 Git）。
2. 安全检查：校验 URL 不含用户名/Token/密钥。
3. 展示变更前后对照表（原 `repoUrl`/`sourceType` → 新 `repoUrl`/`sourceType`）→ **等待用户回复“确认”** → 按本地是否有 `scripts/update.ps1` 分别执行：
   - **有 `scripts/update.ps1`**：调用 `scripts/update.ps1` 传入新参数（`-RepoUrl` / `-SourceType` / `-Branch` / `-ZipUrl` / `-ZipUrlTemplate` 或 `-LocalPath`）；
   - **无 `scripts/update.ps1`（对话框直装场景）**：按上述“无 `update.ps1`”分支，依据新目标源拉取到 `$env:TEMP\wb-office-kit-stage`（或定位本地 `-LocalPath`），运行临时包内的 `scripts/install.ps1` 传入新源参数（或按 `INSTALL_FOR_AI.md` §三方式 B 执行），刷新 6 个技能与 `~/.workbuddy/office-kit-source.json`（绝不覆盖 `~/.workbuddy/office-kit-templates/`），最后清理临时目录。

### 4. 查看与维护团队模板位置（小白问：“团队周报模板放哪了？”）
1. 明确告知并核对本机模板目录：`~/.workbuddy/office-kit-templates/`（Windows 绝对路径直接展开给用户，方便复制打开）。
2. 检查其中 4 个模板文件是否存在及是否已有自定义内容：
   - `weekly-report.template.md`（团队周报模板）
   - `meeting-notes.template.md`（会议纪要模板）
   - `brand-style.template.md`（品牌与汇报风格规范）
   - `glossary.template.md`（业务黑话与统计口径词典）
3. 用大白话告诉同事：直接用**记事本 / VS Code / Typora / WorkBuddy**打开修改即可，以后每次套件更新都会完整保留你的修改；若某文件不小心删掉了，可让我仅补全缺失的那份默认模板（绝不覆盖其它文件）。
