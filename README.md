# training-2026：BA 个人助手工作区

这是 BA 个人助手的运行工作区。平台上的 agent 在这里读取会议原始记录，生成纪要、待办、周报和知识库条目。agent 之间只通过这里的 md 文件交接。AI 的产出先是 draft，经 BA 确认后才是 confirmed。

## 目录

| 目录 | 内容 |
|---|---|
| `projects/<项目>/meetings/raw/` | 原始会议 draft 或逐字稿（输入，只读） |
| `projects/<项目>/meetings/` | 整理后的纪要 |
| `projects/<项目>/todos.md`、`leads.md` | 待办台账、需求线索台账（由 agent 生成） |
| `projects/<项目>/prd/`、`prototype/` | PRD 与评审、原型 |
| `kb/` | 个人知识库（rules、terms、decisions、faq） |
| `weekly/` | 周报 `YYYY-Www.md` |
| `tests/` | 测试用例、实际结果、参考答案 |
| `.ba/` | 分派日志 |
| `tools/check_doc.py` | 检查产出文件的 frontmatter 和来源摘录：`python tools/check_doc.py <文件>` |

工作规则（编号、状态、溯源、异常）见平台里的 skill `ba-conventions`。

测试数据均为虚构（订单退款优化项目）。
