# 需求验收契约：WorkBuddy 全员通用办公提效套件（workbuddy-office-kit）

- **仓库标识**：`workbuddy-office-kit`
- **目标用户**：全员通用 Windows 办公小白（零 Git / 零命令行背景），日常覆盖 **微信/企业微信 + Office/WPS + 飞书/钉钉/云文档**。
- **分发与多源兼容**：
  1. 严格符合 WorkBuddy Agent Plugins 1.0.0 + `ai.workbuddy` 规范（必须通过官方 `validate_plugin.py` 0 错误校验），同时保持标准根目录 `skills/<skill-name>/SKILL.md` 结构。
  2. 支持 **3 种零门槛装载方式**：
     - 对话框直装：同事打开 WorkBuddy 直接粘贴“一句提示词 + 仓库网址”，WorkBuddy 读取 `INSTALL_FOR_AI.md` 自动下载安装全部 Skills；
     - 官方插件/技能导入：支持 WorkBuddy 技能/插件包与 ZIP 导入；
     - Windows 一键脚本：`scripts/install.ps1`、`scripts/update.ps1` 及双击批处理入口 `一键安装.bat` / `一键更新.bat`。
  3. **多源兼容**：不写死 `github.com`，统一通过 `kit-source.config.json`（及脚本 `-RepoUrl` 参数）无缝兼容 **GitHub 公网直连** 与 **公司未来自研内网类 GitHub 仓库**（含离线 ZIP 兜底）。

## 核心能力与组件清单（6 大精悍 Skills，不与 WorkBuddy 内置工具重复造轮子）

1. `office-ask-guide`（小白提问引导助手）：先用 2-3 个白话选择题帮同事把模糊任务（目标/受众/输入文件/交付格式）理清，再自动路由到对应技能。
2. `office-writing-suite`（办公写作与汇报套装）：周报/日报、会议纪要与待办提取、邮件/通知/公告润色；内置严格去 AI 味黑名单词库与多平台零配置适配（企微/微信纯文本、飞书/钉钉结构化群通知、Word 正式文档）。
3. `office-excel-analyst`（表格清洗与数据分析）：多表合并/去重/核对差异、明确统计口径与异常标注、输出管理层一眼看懂的业务结论；协作调用 WorkBuddy 内置 `workbuddy-sheetagent` / `workbuddy-local-office-edit`。
4. `office-ppt-storyteller`（PPT 与可视化汇报）：按结论先行（SCQA/金字塔）+ 一页一核心观点，将零散资料/聊天记录梳理成 PPT 大纲、逐页文案、排版视觉建议与演讲备注，衔接 WorkBuddy 原生 PPT/HTML 汇报生成。
5. `office-file-batch`（办公文件批处理与差异比对）：批量规范重命名、自动归档分类、多文档关键信息提取汇总建表、两版合同/文档逐条找不同与风险提示。
6. `office-kit-manager`（套件管理与一键更新）：支持同事说“更新办公技能包 / 查看已装技能 / 切换内网仓库地址 / 查看团队模板”，自动同步最新技能且**保护用户自定义团队模板不被覆盖**。

## 强制安全护栏与定制槽位（验收红线）

- **绝不覆盖原文件**：所有文档/表格/PPT/文件批处理一律生成带 `_output` / `_cleaned` / 日期后缀的新文件或输出到新目录；禁止覆盖或静默删除原文件。
- **批量操作强制二次确认**：涉及 >1 个文件的重命名、移动、复制汇总或改写前，必须先输出“原路径 → 目标路径”预览对照表，等同事回复“确认”后再执行。
- **防敏感数据外泄**：检测到身份证号、银行卡、薪资、密码/API Key、客户隐私或未公开财报时，强制提示脱敏并禁止外传第三方服务；仓库包内严禁包含任何真实密钥或公司机密。
- **团队规范占位槽位**：提供 `team-templates/` 目录（周报、会议纪要、品牌汇报风、术语表占位模板），各写作/PPT Skill 运行前优先检测并复用用户本地或仓库里的模板。
- **交付文档齐全**：提供管理员 `README.md`、直接甩给同事看的卡片式 `ONBOARDING_FOR_COLLEAGUES.md`、AI 自动装载协议 `INSTALL_FOR_AI.md`，以及 `docs/决策记录.md`、`docs/开发文档记录.md`、`docs/开发与部署踩坑记录.md`。
