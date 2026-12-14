# AI 自动装载协议（INSTALL_FOR_AI.md）

> 本文档面向 **WorkBuddy（或兼容 Agent Skills 规范的 AI 助手）**。当同事在对话框发送“帮我从 `<仓库网址>` 安装办公技能套件”或类似指令时，请严格按本协议分步执行安装、校验与欢迎卡片输出。

---

## 一、触发场景与用户典型口令

同事通常会在 WorkBuddy 对话框直接粘贴类似下面的话：

- 「帮我从 `<仓库网址>` 安装办公技能套件」
- 「帮我安装这个地址里的 WorkBuddy 办公提效技能包：`<仓库网址>`」
- 「帮我用桌面上的 `workbuddy-office-kit.zip` 安装办公技能套件」
- 「帮我更新办公技能包」 / 「把办公技能包切换到公司内网地址 `<新仓库网址>`」

> **注意**：`<仓库网址>` 可以是公网 GitHub 地址，也可以是公司内部 GitLab / Gitea / 自研类 GitHub 仓库地址，或本地离线目录 / ZIP 路径。**严禁假设或写死 `github.com`**。

---

## 二、套件核心元数据约定

| 项目 | 精确值 / 路径 |
|---|---|
| 套件名称 | `workbuddy-office-kit` |
| 仓库多源配置文件 | `kit-source.config.json` |
| 本机技能安装目录 | `~/.workbuddy/skills/`（Windows 为 `%USERPROFILE%\.workbuddy\skills\`） |
| 声明安装的 6 个技能 | `office-ask-guide`、`office-writing-suite`、`office-excel-analyst`、`office-ppt-storyteller`、`office-file-batch`、`office-kit-manager` |
| 本机团队模板目录（更新不覆盖） | `~/.workbuddy/office-kit-templates/` |
| 本机多源状态记录文件 | `~/.workbuddy/office-kit-source.json` |
| 可选本地插件市场目录 | `~/.workbuddy/plugins/marketplaces/workbuddy-plugins-local/workbuddy-office-kit/` |

---

## 三、AI 执行安装标准步骤（Windows 优先）

### 方式 A（推荐）：拉取仓库或下载 ZIP 后调用内置 `scripts/install.ps1`

1. **判断来源类型**：
   - 若用户提供的是**本地文件夹或 `.zip` 文件路径**，记为 `LOCAL_PATH`。
   - 若用户提供的是**远程 URL**，记为 `REPO_URL`（如用户直接给出 `.zip` 下载链接，则记为 `ZIP_URL`）。
2. **获取套件到临时目录**（仅当不是本地文件夹时）：
   - **优先尝试 Git（若本机存在 `git`）**：
     ```powershell
     git clone --depth 1 "<REPO_URL>" "$env:TEMP\wb-office-kit-stage"
     ```
   - **若本机无 Git 或克隆失败，自动回退免 Git 的 ZIP 下载**（依次尝试兼容模板，启用 TLS 1.2 + `-UseBasicParsing`）：
     1. `{repoUrl}/archive/refs/heads/{branch}.zip`（GitHub / 通用仓库）
     2. `{repoUrl}/-/archive/{branch}/{repoName}-{branch}.zip`（GitLab / 内网 GitLab）
     3. `{repoUrl}/archive/{branch}.zip`（Gitea / Forgejo）
     > 若分支不是 `main`，可回退尝试 `master` 或用户指定的分支名。
   - 解压到 `$env:TEMP\wb-office-kit-stage`，定位包含 `skills/` 的根目录（兼容顶层多套一层 `<repo>-<branch>/` 目录的情况）。
3. **执行一键安装脚本**（自动完成技能安装、模板首次初始化、写源配置）：
   - 远程地址安装：
     ```powershell
     powershell -NoProfile -ExecutionPolicy Bypass -File "<KIT_ROOT>\scripts\install.ps1" -RepoUrl "<REPO_URL>"
     ```
   - 如用户同时希望注册到 WorkBuddy 本地插件市场，可追加 `-RegisterMarketplace` 参数：
     ```powershell
     powershell -NoProfile -ExecutionPolicy Bypass -File "<KIT_ROOT>\scripts\install.ps1" -RepoUrl "<REPO_URL>" -RegisterMarketplace
     ```
   - 如为本地目录或本地 ZIP 离线安装：
     ```powershell
     powershell -NoProfile -ExecutionPolicy Bypass -File "<KIT_ROOT>\scripts\install.ps1" -LocalPath "<LOCAL_PATH>"
     ```
4. **清理临时目录**：删除 `$env:TEMP\wb-office-kit-stage`（严禁删除用户本地原始文件或下载目录里的原 ZIP）。

### 方式 B（脚本不可用时的纯手工等价步骤）

若环境限制无法运行 `.ps1` 脚本，AI 可按以下安全规则直接完成文件操作：
1. 读取源包根目录 `kit-source.config.json` 中的 `skills` 数组（6 个技能名）。
2. 确保 `~/.workbuddy/skills/` 存在；**仅将这 6 个技能目录**（`skills/<name>/`）复制到 `~/.workbuddy/skills/<name>/`。
   - **绝对禁止**删除或覆盖 `~/.workbuddy/skills/` 下其他不属于本套件的技能！
3. 确保 `~/.workbuddy/office-kit-templates/` 存在；将 `team-templates/` 下的 4 个 `.template.md` 与 `README.md` **仅在目标文件不存在时**复制过去。
   - **绝对禁止**覆盖用户已修改过的本地模板文件！
4. 写入 `~/.workbuddy/office-kit-source.json`（UTF-8 无 BOM），包含以下字段：
   - `schemaVersion` (`"1.0.0"`)、`kitName` (`"workbuddy-office-kit"`)、`installedVersion`、`sourceType`、`repoUrl`、`branch`、`zipUrlTemplate`、`zipUrl`、`localSourcePath`、`installMode`、`skillsDir`、`templatesDir`、`marketplacePluginDir`、`installedSkills`、`installedAt`、`updatedAt`。

---

## 四、更新与切换内网源协议

当用户后续提出更新或换源时：
- **检查更新 / 查看状态**：执行 `scripts/update.ps1 -CheckOnly`（或读取 `~/.workbuddy/office-kit-source.json` 并核对 6 个技能目录）。
- **直接更新**：执行 `scripts/update.ps1`（自动复用 `~/.workbuddy/office-kit-source.json` 中记录的源，**绝不覆盖 `~/.workbuddy/office-kit-templates/`**）。
- **切换到公司内网仓库**：
  ```powershell
  powershell -NoProfile -ExecutionPolicy Bypass -File "<KIT_ROOT>\scripts\update.ps1" -RepoUrl "<公司内网仓库网址>" -SourceType gitlab
  ```
  （内网为 Gitea/其他平台时对应传 `-SourceType gitea` / `generic-git`，或通过 `-ZipUrl "<内网ZIP直链>"` 覆盖）。

---

## 五、安装后强制自检清单

在向同事汇报“安装成功”之前，必须逐项确认：
- [ ] `~/.workbuddy/skills/` 下全部 6 个 `SKILL.md` 均存在：
  - `office-ask-guide/SKILL.md`
  - `office-writing-suite/SKILL.md`
  - `office-excel-analyst/SKILL.md`
  - `office-ppt-storyteller/SKILL.md`
  - `office-file-batch/SKILL.md`
  - `office-kit-manager/SKILL.md`
- [ ] `~/.workbuddy/office-kit-templates/` 已存在，且已有用户模板未被覆盖。
- [ ] `~/.workbuddy/office-kit-source.json` 已成功写入且为合法 JSON。
- [ ] 全程未输出或记录任何用户密码、Token 或敏感文件明文。

---

## 六、安装完成后的标准欢迎卡片（请直接呈现给同事）

自检全部通过后，向同事输出下面风格的简洁友好欢迎卡片（不要堆砌技术术语）：

```markdown
🎉 **全员办公提效套件（v1.0.0）已安装完成！**

你现在已经拥有 6 位随叫随到的办公小助手（重启或新建对话即可立即生效）：
1. 🧭 **提问引导助手** — 需求太模糊？我先问你 2~3 个选择题，帮你理清再干活
2. ✍️ **办公写作套装** — 周报/日报、会议纪要、通知润色，去 AI 味、企微/微信/飞书/钉钉直接贴
3. 📊 **表格清洗与分析** — 多表核对差异、去重清洗、写给老板一眼看懂的 3 条结论
4. 🎞️ **PPT 汇报梳理** — 把聊天记录和零散资料变成逻辑清晰的 PPT 大纲与逐页排版建议
5. 📁 **文件安全批处理** — 批量规范重命名、自动归档、多文档汇总建表、两版合同找不同
6. 🔄 **套件一键管理** — 以后想更新、换公司内网源或找团队模板，直接跟我说就行

💡 **马上试试看（直接复制下面任意一句发给我）：**
- 「我想整理一份周报，你先问我几个问题再帮我写」
- 「把这段会议速记整理成飞书群可以直接发的会议纪要和待办表」
- 「帮我把桌面这个文件夹里的文件按“日期_主题”重命名，先给我看清单」

🛡️ **安心提醒**：所有改写与批处理都会生成新副本、**绝不覆盖你的原文件**；批量操作多个文件前会先给你看对照表，等你回复“确认”才执行。
📂 **你的专属团队模板目录**：`~/.workbuddy/office-kit-templates/`（以后升级技能包绝不覆盖你的个性化修改）。
```
