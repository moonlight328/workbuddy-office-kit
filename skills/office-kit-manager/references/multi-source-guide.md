# 多源配置、脚本协议与模板保护指南（multi-source-guide）

本参考文档为 `office-kit-manager` 的精确协议说明书，与仓库根 `kit-source.config.json`、用户本机 `~/.workbuddy/office-kit-source.json` 及 `scripts/update.ps1` 保持 100% 一致。

---

## 一、配置文件精确 Schema

### 1. 仓库根配置：`kit-source.config.json`

```json
{
  "schemaVersion": "1.0.0",
  "kitName": "workbuddy-office-kit",
  "version": "1.0.0",
  "sourceType": "github",
  "repoUrl": "https://example-git.company.internal/<组织>/workbuddy-office-kit",
  "branch": "main",
  "zipUrlTemplate": "{repoUrl}/archive/refs/heads/{branch}.zip",
  "fallbackZipUrlTemplates": [
    "{repoUrl}/-/archive/{branch}/workbuddy-office-kit-{branch}.zip",
    "{repoUrl}/archive/{branch}.zip"
  ],
  "skills": [
    "office-ask-guide",
    "office-writing-suite",
    "office-excel-analyst",
    "office-ppt-storyteller",
    "office-file-batch",
    "office-kit-manager"
  ],
  "templatesDir": "team-templates"
}
```

### 2. 用户本机源配置：`~/.workbuddy/office-kit-source.json`

| 字段 | 类型 | 说明 |
|---|---|---|
| `schemaVersion` | string | 配置协议版本（如 `"1.0.0"`） |
| `kitName` | string | 固定为 `"workbuddy-office-kit"` |
| `installedVersion` | string | 本机当前已安装版本号 |
| `sourceType` | string | `"github"` \| `"gitlab"` \| `"gitea"` \| `"generic-git"` \| `"local"` |
| `repoUrl` | string | 当前绑定的仓库地址（不含 `.git` 或凭据） |
| `branch` | string | 跟踪分支名（默认 `"main"`） |
| `zipUrl` | string | 可选，直连 ZIP 下载覆盖地址（优先于模板推导） |
| `zipUrlTemplate` | string | 无 Git 环境回退下载 ZIP 的 URL 模板（支持 `{repoUrl}` 与 `{branch}` 占位符） |
| `localSourcePath` | string | 离线安装/更新时的本地目录或 `.zip` 文件路径 |
| `installMode` | string | `"git"` \| `"zip"` \| `"local-dir"` \| `"local-zip"` |
| `skillsDir` | string | 本机技能安装根目录（`~/.workbuddy/skills`） |
| `templatesDir` | string | 本机团队模板目录（`~/.workbuddy/office-kit-templates`） |
| `marketplacePluginDir` | string | 可选本地市场注册目录（`~/.workbuddy/plugins/marketplaces/workbuddy-plugins-local/workbuddy-office-kit`） |
| `installedSkills` | string[] | 当前套件管理的 6 个技能名列表 |
| `installedAt` | string | 首次安装时间戳（ISO-8601） |
| `updatedAt` | string | 最近一次更新时间戳（ISO-8601） |

---

## 二、5 种仓库源（`sourceType`）与 ZIP 模板推导规则

当同事切换仓库源时，若未显式提供 `zipUrlTemplate`，按平台类型推导（所有示例均使用占位域名，严禁硬编码真实公司机密或个人账号）：

| `sourceType` | 适用场景 | 典型 `zipUrlTemplate` | 说明 |
|---|---|---|---|
| `github` | 公网 GitHub 或 GitHub Enterprise | `{repoUrl}/archive/refs/heads/{branch}.zip` | 兼容纯小白无 Git 电脑直下 ZIP |
| `gitlab` | 公司自建 GitLab / 极狐 | `{repoUrl}/-/archive/{branch}/{repoName}-{branch}.zip` | 含 `/-/` 路径段 |
| `gitea` | 内网 Gitea / Forgejo / Gogs | `{repoUrl}/archive/{branch}.zip` | 轻量内网仓库常见格式 |
| `generic-git` | 其他自研类 GitHub 代码平台 | 从该平台“下载 ZIP”按钮复制 URL 后用 `{branch}` 参数化 | 若无法下载 ZIP，提示安装 Git 或使用离线 ZIP |
| `local` | 纯内网隔离电脑 / U 盘分发 | 无需网络 URL，读取 `localSourcePath` | 指向本地 `.zip` 或已解压套件目录 |

> ⚠️ **安全拦截**：若用户输入的 URL 含有 `username:password@` 或 `?private_token=`、`?access_token=` 等查询凭据，**必须立即提醒用户剥离凭据**，切勿写入 `~/.workbuddy/office-kit-source.json`。

---

## 三、`scripts/update.ps1` 参数对照表

调用仓库中的 `scripts/update.ps1` 时，严格使用以下受支持参数（Windows PowerShell 5.1 兼容）：

| 参数 | 用途 | 常见组合示例 |
|---|---|---|
| `-CheckOnly` | 仅检查远端版本与本地差异，不修改任何文件 | `scripts/update.ps1 -CheckOnly` |
| `-RepoUrl` | 指定或切换仓库源地址 | `scripts/update.ps1 -RepoUrl "https://git.company.internal/team/workbuddy-office-kit" -SourceType gitlab` |
| `-Branch` | 指定分支（默认读取本机配置或 `main`） | `-Branch main` |
| `-SourceType` | 指定仓库类型（`github`/`gitlab`/`gitea`/`generic-git`/`local`） | `-SourceType gitea` |
| `-ZipUrl` | 直接指定 ZIP 下载覆盖地址（写入 `zipUrl`，优先于模板推导） | `-ZipUrl "https://git.company.internal/team/workbuddy-office-kit/archive/main.zip"` |
| `-ZipUrlTemplate` | 自定义内网平台 ZIP 下载模板 | `-ZipUrlTemplate "{repoUrl}/archive/{branch}.zip"` |
| `-LocalPath` | 使用本地 `.zip` 压缩包或本地目录离线更新 | `scripts/update.ps1 -LocalPath "D:\Downloads\workbuddy-office-kit.zip"` |
| `-RegisterMarketplace` | 同步更新本地插件市场目录注册副本 | `-RegisterMarketplace` |
| `-WorkBuddyDir` | 自定义本机 WorkBuddy 配置根目录（默认为 `~/.workbuddy`） | `-WorkBuddyDir "D:\CustomWorkBuddy"` |

---

## 四、无本地仓库副本（对话框直装后）的更新与换源路径

通过“对话框直装”（`INSTALL_FOR_AI.md`）安装完成后，临时拉取目录已被清理，且 `install.ps1` 仅把 `skills/` 与默认模板复制到 `~/.workbuddy/`，**用户本机不会保留 `scripts/update.ps1`**。此时执行更新或切换仓库源，按以下标准分支操作：

1. **读取本机状态**：从 `~/.workbuddy/office-kit-source.json` 读取当前 `repoUrl`、`branch`、`sourceType`、`zipUrl`、`zipUrlTemplate`、`localSourcePath` 及 `marketplacePluginDir`（若为换源场景，则以用户确认后的新参数替换目标源）。
2. **拉取源包到临时目录**（参考 `INSTALL_FOR_AI.md` §三方式 A）：
   - **远程更新 / 换源**：
     - 有 `git` 且未指定纯 ZIP 覆盖时：`git clone --depth 1 --branch "<branch>" "<repoUrl>" "$env:TEMP\wb-office-kit-stage"`；
     - 无 `git` 或克隆失败时：优先使用 `zipUrl`，否则依次用 `zipUrlTemplate` 及回退模板下载 ZIP 并解压到 `$env:TEMP\wb-office-kit-stage`（定位包含 `skills/` 的根目录）。
   - **本地离线 ZIP / 目录更新**：直接将 `localSourcePath`（或用户新提供的 `-LocalPath`）传给安装脚本（若本地包是已解压目录，直接调用其中的 `scripts/install.ps1 -LocalPath "<目录>"`；若为 `.zip` 文件，先解压到 `$env:TEMP\wb-office-kit-stage` 再运行其 `scripts/install.ps1 -LocalPath "<原ZIP路径>"`）。
3. **执行临时包内的 `scripts/install.ps1`**：
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File "$env:TEMP\wb-office-kit-stage\scripts\install.ps1" -RepoUrl "<目标RepoUrl>" -Branch "<目标Branch>" -SourceType "<目标SourceType>"
   ```
   - 如使用了直连 ZIP 或自定义模板，追加 `-ZipUrl` 或 `-ZipUrlTemplate`；
   - 如本机原先已启用本地市场注册（`marketplacePluginDir` 非空），追加 `-RegisterMarketplace`。
   - 若环境策略禁止运行 `.ps1`，按 `INSTALL_FOR_AI.md` §三方式 B 手工同步 6 个技能目录，**仅补缺** `~/.workbuddy/office-kit-templates/`（绝不覆盖），并重写 `~/.workbuddy/office-kit-source.json`。
4. **清理临时目录**：完成后删除 `$env:TEMP\wb-office-kit-stage`（**绝不删除**用户下载目录中的原始 `.zip` 或本地文件夹）。

---

## 五、模板保护机制与常见故障排查

### 1. 模板保护铁律
- 更新脚本与 `office-kit-manager` 只向 `~/.workbuddy/office-kit-templates/` 执行**“仅补缺、不覆盖”**：
  - 文件已存在 → **跳过，保留用户自定义内容**；
  - 文件缺失 → 从套件 `team-templates/` 复制一份默认占位模板。

### 2. 小白常见异常排查

| 现象 | 常见根因 | 给同事的解决方法 |
|---|---|---|
| 提示“找不到 git 命令” | 办公电脑未装 Git | **无需装 Git**：脚本会自动回退走 ZIP 下载；若内网 ZIP 下载受限，让管理员发一个套件 `.zip` 压缩包，用 `-LocalPath` 离线更新 |
| 内网 HTTPS 证书报错 / 无法连接 | 公司内网使用自签名证书或需走内网代理 | 请 IT 提供内网根证书导入系统受信任根存储，或先在浏览器下载仓库 ZIP 后用“离线 ZIP 导入”更新 |
| 解压本地 ZIP 后提示找不到 `skills/` | 浏览器下载或打包时多嵌套了一层根目录（如 `workbuddy-office-kit-main/workbuddy-office-kit/skills/`） | 指引用户打开包内最里层包含 `kit-source.config.json` 与 `skills/` 的那一层目录再导入 |
| 更新后 WorkBuddy 仍看到旧版技能行为 | 对话会话缓存了旧版上下文 | 提示用户新建一个 WorkBuddy 对话窗口即可生效 |
