---
name: design-iterate
description: 首页/落地页/UI 的视觉迭代闭环——先锁设计规格再改代码，每轮改完自动截图、与参考图做像素 diff 与视觉评分，定位差异后定向修改，循环到评分收敛。当用户说"改首页/调 UI/改样式/不满意/再改改/看起来不对"时使用。
whenToUse: 任何需要多轮视觉打磨的页面工作；用户口头反馈"不对/差点意思"但说不清具体差异时；想把人肉看效果换成自动对比时。
---

# design-iterate：视觉迭代闭环（把反馈回路压到秒级）

## 0. 为什么改首页总不满意

不是模型慢，是**反馈回路太长**：改 → 人肉刷新截图 → 口述问题 → 再改，每轮分钟级且信息损失大。本 skill 把「看效果」变成确定性的截图+diff，模型每轮只对**量化差异**负责。

## 1. 先锁规格（避免"改了才知道不要"）

动手前和用户确认一次（`ask_user_question`，一次问清）：
- 参考图/目标风格（可给 URL 或本地图）
- 栅格与断点、主色/强调色、字体层级、组件清单、间距规范

把规格写进 `design-spec.md`（页面同目录），之后所有修改以此为准，不再凭感觉。

## 2. 迭代循环（每轮）

```
① 改代码（最小 diff，只动本轮目标）
② 截图  agent-browser screenshot <url> --full-page → current.png
③ diff  python <skill目录>\scripts\visual_diff.py reference.png current.png
        → 输出差异区域数、差异像素比、diff 图 diff.png
④ 评分  用视觉模型（modlens_read_image / magpie-vision analyze_image）
        对 current.png 按 spec 打分，列出与 spec 的具体偏差
⑤ 定向修：只修 ③④ 列出的差异，不整页重写
⑥ 收敛判定：diff 像素比 < 阈值（默认 2%）且视觉评分 ≥ 8/10 → 交付
```

## 3. visual_diff.py 用法

```powershell
& "<runtime python>" "<skill目录>\scripts\visual_diff.py" reference.png current.png --out diff.png
```
输出：`regions=<N> diff=<x.x%> size=WxH`。`--json` 可机读。

## 4. 规则

- **一轮只修一组差异**（如"只调 hero 区间距"），避免回归看不见。
- diff 图留存（`shots/` 目录），用户随时可回看每轮变化。
- 连续 2 轮评分不升 → 停下来，向用户呈图并问方向（一次只问一个阻塞项）。
- 每轮结束把结论写一行进 `design-log.md`（轮次/改了什么/评分/diff%），防止重复试错。

## 5. 最小验收

- 规格文档存在且被引用；
- 每轮有截图 + diff 数值 + 评分三件套；
- 收敛判据明确达成才宣告"满意"；
- design-log.md 可回放整个迭代过程。
