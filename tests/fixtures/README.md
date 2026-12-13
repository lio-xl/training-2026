# 测试夹具

仓库是只读的，agent 的产出不会写回这里。为了让测试任务互不依赖，这里存放已经由 BA 确认过的产出，测试任务开始时复制到仓库根目录使用：

```
cp -r tests/fixtures/projects/. projects/
```

| 文件 | 来源 |
|---|---|
| `projects/order-refund/meetings/2026-12-07_01.md` | 第一轮 @纪要 产出，BA 于 2026-12-13 确认归档 |
| `projects/order-refund/todos.md` | 同上 |
| `projects/order-refund/leads.md` | 同上 |

夹具只能由人更新，agent 不修改这里的文件。

修改记录：2026-12-14，Squad 由 7 个成员合并为 3 个，A-003 的执行者由 `@兜底` 改为 `@文档`。
