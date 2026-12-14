# 团队自定义模板槽位（team-templates）

本目录用于存放团队/部门统一的办公写作与汇报规范模板，**所有模板开箱即用，也可按团队习惯自由修改**。

## 包含的 4 个标准模板

| 文件名 | 用途 | 优先读取的技能 |
|---|---|---|
| `weekly-report.template.md` | 团队周报/日报固定栏位与汇报风格 | `office-writing-suite` |
| `meeting-notes.template.md` | 会议纪要与行动项（Action Items）结构 | `office-writing-suite` |
| `brand-style.template.md` | 汇报语气、PPT 配色与视觉/版式偏好 | `office-writing-suite`、`office-ppt-storyteller` |
| `glossary.template.md` | 公司/部门内部缩写、产品名与高频术语表 | `office-writing-suite`、`office-ppt-storyteller`、`office-excel-analyst` |

## 本机路径与更新保护机制

1. 首次安装套件时，系统会自动将上述 4 个模板复制到你的本机用户目录：
   - Windows 路径：`%USERPROFILE%\.workbuddy\office-kit-templates\`（即 `~/.workbuddy/office-kit-templates/`）
2. 你可以直接用记事本或任意文档工具打开该目录下的 `.template.md` 文件，把示例占位内容替换成自己团队的真实写法。
3. **更新保护**：后续运行「一键更新」或在 WorkBuddy 中说“更新办公技能包”时，脚本**只更新技能本身，绝不覆盖你在 `~/.workbuddy/office-kit-templates/` 中已经修改过的任何模板文件**；仅当未来套件新增了你本机还没有的新模板文件时，才会补充复制。

## 技能读取优先级

各办公技能在生成周报、会议纪要、PPT 或润色通知时，会按以下顺序优先检测并复用模板：
1. 用户本机定制目录：`~/.workbuddy/office-kit-templates/`
2. 当前仓库/插件目录下的默认模板：`team-templates/`
3. 若以上均不存在，则回退到技能内置的通用默认结构。

> **安全提醒**：如果团队计划把定制后的模板提交回内部仓库共享，**严禁在模板中写入真实客户隐私、薪资数据、内部密码、API Key 或未公开财务数字**。
