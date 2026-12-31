---
name: zhijian
description: 管理知间 macOS 个人概念词典。用户提到查词、记到词典、沉淀概念、从文章或对话筛词、整理术语、词条增删改查、阅读集、恢复和复习时使用。普通问答只解释，除非明确要求，勿自动写库。
---

# 知间

使用本机 zhijian MCP。工具名在客户端可能带 mcp__zhijian__ 前缀。中英文、简称、别名指向同一概念时只保留一条。优先给出用户要的结果，日常查改无需跑整套新词筛选。

## 什么时候收

先问自己，离开这篇材料后，这个概念下次能帮用户判断、解释或区分什么？用具体场景回答。找不到就跳过，允许整篇零收录。

- 上下文有重复遇见的证据，选 repeated。切勿凭空声称用户反复遇见。
- 会改变一个具体决策或解释一个错误，选 decision。
- 两个近邻经常被混淆，可给出判断差异，选 confusion。
- 缺了它就看不懂主线，换个场景也能复用，选 prerequisite。
- 用户点名要记且有明确含义，选 explicit。普通提及用 mention，跳过。
- 不将任务进度、一次性命令、文章标题、人名清单、版本数字、项目代号、营销词或孤立缩写凑成词条。短期事实写进已有词条的语境，敏感信息不入库。
- 仅问“是什么意思”“哪些值得收”只答或给候选。用户明确要求“收录”“沉淀进词典”“导入”时，对符合要求的项直接执行，不重复确认。明确要求原样迁移已有备份时保留原文和进度。

## 新概念逐条检查

1. 先 search_entries 查标题、英文全称、简称和常用译名。必要时翻页或查 trash_only。get_entry 读可能的同义项。一个概念多个名字用 aliases。不同概念的对照用 kind=comparison，注明比较维度和区别，勿把双方列成别名。关联概念用核实存在的 relatedIDs。
2. 写出能在桌面独立读懂的 summary。用自己的话交代“它是什么、解决什么问题或怎么起作用”，通常一两句。删掉术语后仍能说明含义。避免循环定义、只翻译英文、无依据的绝对化结论。数字和结论写明适用条件。
3. 至少加一个能检验理解的例子或边界。details 写具体情境与结果，analogy 写贴切比喻，caveat 写反例、失效条件或易混点。选最有帮助的字段。比喻可能误导时说明边界。复用合适的 category。
4. 来源可回溯。sourceTitle 用真实材料标题或明确标注的用户笔记、对话主题。sourceURL 只放真实链接。sourceExcerpt 只摘实际提供的原文。无法核实的推断暂缓。不可编造出处、代写 personalNote、记录虚假掌握度。
5. 调用只读 assess_entry，传 entry、trigger、useCase 和 grounded。useCase 写下次会怎么用，grounded 仅在材料支持关键事实时为 true。旧连接未列出该工具时使用下方 CLI 的 assess。工具只查结构和名称，需自己判断语义重复、证据是否支持说法、例子能否区分近邻。
6. skip 就跳过。hold 指出缺口，能据原材料补齐就修正后再检。checkExisting 看 matches 中的 id 和 inTrash，读取原条后判断。已有同义项且无增量就跳过，授权范围内只补充净新增内容。废纸篓命中时先说明，不擅自复活。确为同名不同义时用领域限定词消歧。candidate 且人工复核通过、用户授权收录时才 create_entry，参数只传 entry 和可选 collection_id。入库前检查同批候选之间的中英文和别名重复。批量用 import_entries，只传通过的 entries 与可选 collectionTitle、collectionSubtitle，保留原文顺序；整批原子执行，重复标题跳过，不覆盖旧词。
7. 写后 get_entry 核对。汇报实际新增、补充、跳过和暂缓的数量及关键原因。不要凑数量。

### 判断示例

“今天开了三个实例”只是任务记录，跳过。“重试付款为什么没有重复扣款”能帮助判断重试是否安全，适合整理为幂等性。下面仅示范预检，不要写入示例。

```json
{
  "trigger": "decision",
  "useCase": "支付请求超时后，判断能否直接重试。",
  "grounded": true,
  "entry": {
    "title": "幂等性",
    "english": "Idempotency",
    "summary": "同一个操作重复执行多次，产生的预期效果和只执行一次相同。",
    "details": "用同一笔订单的唯一标识去重，即使收到两次付款请求，也只扣一次款。",
    "caveat": "两次返回的状态码可能不同，判断时要看最终业务效果。",
    "sourceTitle": "示范笔记《支付请求重试》"
  }
}
```

## 日常管理

- 查询用 search_entries，再 get_entry。完整正文在 content，revision 在顶层。多个同名候选先区分。library_stats、list_collections、get_history 分别查概况、阅读集和历史。
- 修改、删除、恢复、复习、回滚前重新 get_entry，把读到的 revision 作为 expected_revision。冲突时重新读取并核对变化，不猜版本，不强制覆盖。
- update_entry 只传 id、expected_revision、patch。保留其他字段，特别是来源和个人笔记。数组整体替换，先合并需要保留的值。revert_entry 还需一个已核对的 history_id。
- delete_entry 移入废纸篓。恢复用 restore_entry。只有用户明确要求永久清空全部废纸篓时才传 empty_trash 的 confirm=true。review_entry 只在用户给出自评时记录，0 还没懂，1 有点模糊，2 能讲明白。
- 断开 MCP 时优先用已安装的 `"$HOME/Applications/知间.app/Contents/MacOS/zhijian"`。仓库内可用 `scripts/zhijian`。先看 help。list --query、get ID、assess --json -、create --json -、update ID --revision N --json -、delete ID --revision N、restore ID --revision N 与 MCP 共用词库。create 输入 entry 内部对象，update 输入 patch 内部对象，assess 输入上面的完整对象。不得直接读写 SQLite。测试使用独立临时库。
