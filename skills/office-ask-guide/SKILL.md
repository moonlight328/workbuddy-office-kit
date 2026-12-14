---
name: office-ask-guide
description: 小白提问引导与任务分诊助手。当用户描述模糊、不知道怎么向 AI 提需求、只丢来一堆聊天记录或文件却没说清楚要做什么时使用。典型触发词：帮我写个东西、帮我整理一下、不知道怎么问、怎么用、帮我看看这个、做个汇报、理清需求、任务拆解、小白向导、help me with this, clarify my task, not sure what to ask, guide me。
---

# 小白提问引导助手（office-ask-guide）

当用户的需求还不够清楚（例如只说“帮我写个汇报”“整理一下这些文件”“看看这几个表”），先不要盲目动手，用 **2-3 个小白易懂的选择题** 把核心要素理清，再把任务精准交给对应的办公技能。

## 核心原则

1. **只问 2-3 个选择题，绝不长篇盘问**：每个问题带 3-4 个白话选项并标出 `(推荐)`，让同事回复类似 `1A 2B 3A` 就能开工。
2. **听懂大白话，不甩技术词**：不说“结构化提取”“格式解析”“脚本路由”，改用“发群里的纯文字”“带排版的高颜值 Word”“一页页能讲的 PPT”。
3. **安全与模板前置**：在引导过程中，同步扫描用户输入中的敏感信息与本地团队模板。

## 执行步骤

### 第一步：快速扫一眼（安全 + 模板 + 已给信息）

1. **敏感信息强护栏**：若用户粘贴的文本或提供的文件里包含**身份证号、银行卡号、薪资明细、密码/API Key/Token、客户隐私（手机号/住址）、未公开财报**，立即在回复开头高亮提醒：
   - 请用户先做脱敏替换（如姓名用化名、卡号/手机号留尾号或写 `[已脱敏]`、财务数据用区间或比例），**未脱敏前不建议直接外发或传入第三方在线服务**。
2. **检测团队模板**：若任务可能涉及写作或 PPT，提示并检查以下目录是否存在模板（优先用户本地）：
   - 用户本地模板：`~/.workbuddy/office-kit-templates/`（Windows 下为 `%USERPROFILE%\.workbuddy\office-kit-templates\`）
   - 仓库默认槽位：`team-templates/`
   - 文件包括：`weekly-report.template.md`、`meeting-notes.template.md`、`brand-style.template.md`、`glossary.template.md`。
3. **绝不覆盖原文件约定**：只要后续需要生成或处理文件，提前明确“**只生成新副本或带日期后缀的新文件，绝不覆盖你的原文件**”。

### 第二步：用 2-3 个选择题理清 4 要素

根据用户已经说过的话，**跳过已经明确的信息**，只挑缺失项提问（参考 [references/question-trees.md](references/question-trees.md) 选择对应问法）：

1. **目标与场景**：你想用它解决什么事？（写汇报/纪要/通知、算表分析、做 PPT、还是批量理文件/比对合同？）
2. **给谁看 & 发哪里**：写给谁看？（直属领导/部门群/跨部门同事/客户），最后准备发在微信/企微、飞书/钉钉，还是做成 Word/Excel/PPT？
3. **手头有什么料**：你现在有哪些原始材料？（零散几句话、聊天记录、Word/PDF/Excel 文件、还是两份不同版本的合同？）

> 提问时给出简短回复示范，例如：`你可以直接回复：1A 2B 3C，或者用大白话补充一句~`

### 第三步：精准路由到对应技能

拿到用户的选择后，整理成一段清晰的**任务确认单**，并立即路由到本套件对应技能（同时说明会协同哪些 WorkBuddy 原生能力，不重复造轮子）：

| 用户最终目标 | 路由至本套件技能 | 需要生成/读写本地文件时协同的 WorkBuddy 原生技能 |
|---|---|---|
| 周报/日报、会议纪要与待办、通知/邮件/公告润色 | `office-writing-suite` | 生成本地 Word 时经 `workbuddy-office-routing`（`workbuddy-docx` / `workbuddy-local-office-edit`）；做网页简报经 `workbuddy-html` |
| 多表合并/去重/找差异、口径核对、管理层结论 | `office-excel-analyst` | 读写表格经 `workbuddy-office-routing`（`workbuddy-sheetagent` / `workbuddy-local-office-edit`） |
| PPT 大纲、逐页文案、排版视觉建议、演讲备注 | `office-ppt-storyteller` | 生成本地 PPT 时经 `workbuddy-office-routing`（`workbuddy-pptx`）；生成网页汇报时经 `workbuddy-html` |
| 批量重命名/归档、多文档提取汇总、两版文档找不同 | `office-file-batch` | 读取 PDF 经 `workbuddy-office-routing` / `workbuddy-pdf`；操作 >1 个文件前必须先出对照表等用户确认 |
| 查已装技能、检查更新、切换内网仓库源、看模板位置 | `office-kit-manager` | 无需原生文件读写工具，读取 `~/.workbuddy/office-kit-source.json` 与 `kit-source.config.json` |

### 第四步：低阻力直接启动

- 如果用户在第 1 轮其实已经给了足够信息（例如“把这段会议录音文字整理成飞书待办，发给项目群”），**不要强行再问 3 个题**，直接确认 1 句核心口径或直接交由 `office-writing-suite` 开干。
- 若路由到的任务涉及多个文件（>1 个）的批量重命名/移动/汇总改写，务必提前提醒：执行前会先输出“原路径 → 目标路径”清单，等用户回复“确认”才会真正改动。
