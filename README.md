# Design Skills

一套面向 AI 编码工具的设计技能集——Claude Code、Cursor、Codex、Windsurf、DSH（DeepSeek Harness）以及任何能读取 Markdown 规则文件的工具。

每个技能是一个自包含的文件夹，核心是一份 `SKILL.md`。按需安装，只装你需要的。

## 技能列表

| 技能 | 作用 |
|---|---|
| `landing-page-design` | 从零构建落地页——需求澄清提问、页面结构、转化文案，外加一套完整视觉系统（字体、间距、圆角、动效） |
| `figma-designer` | 在 Figma 内以真实结构做设计：间距/圆角/颜色变量、命名文本样式、auto layout、全状态组件，以及随 token 更新的 Foundations 画板 |

## 安装

使用 skills CLI（需要 Node.js）：

```bash
npx skills add nircikt/dsh-design-skills
```

列出技能后选择要装哪些、装给哪些 agent。加参数跳过交互：

```bash
# 只装一个技能
npx skills add nircikt/dsh-design-skills --skill landing-page-design

# 指定 agent
npx skills add nircikt/dsh-design-skills -a claude-code -a cursor

# 装到用户级（而不是项目级）
npx skills add nircikt/dsh-design-skills -g

# 只看有哪些，不安装
npx skills add nircikt/dsh-design-skills --list
```

加 `-y` 跳过确认。技能会落到 `.claude/skills/`（Claude Code）或 `.agents/skills/`（Cursor、Codex 等）。之后用 `npx skills update` 拉取更新。

### 手动安装

Claude Code：

```bash
mkdir -p .claude/skills
cp -r skills/<skill-name> .claude/skills/
```

Cursor：把 `skills/<skill-name>/SKILL.md` 内容贴到 **Settings → Rules for AI**，或放到 `.cursor/rules/`。

其他工具：

| 工具 | 路径 |
|---|---|
| Codex | `AGENTS.md` |
| Windsurf | `.windsurfrules` |
| Cline | `.clinerules` |
| 通用 | 贴进系统提示词 |

### 安装到 DSH

仓库自带同步脚本（克隆后运行一次，之后改库即改本机）：

```powershell
git clone https://github.com/nircikt/magpie-design-skills.git
cd magpie-design-skills
.\sync-to-dsh.ps1
```

脚本会 `git pull` 拉取最新代码，把每个技能放进 magpie library（真身），并在 DSH 技能目录建 junction 指向它。之后更新仓库内容，再跑一次 `.\sync-to-dsh.ps1` 即可同步。新开会话即可通过 `/技能名` 触发。

也可以手动安装（不推荐，普通目录会被 magpie 重启逻辑干扰）：

```powershell
Copy-Item -Recurse skills/landing-page-design <DSH_HOME>\skills\
Copy-Item -Recurse skills/figma-designer <DSH_HOME>\skills\
```

## 自定义

每个技能的视觉取值（字体、颜色、间距、动效）集中在文件底部的一个 section。改那个 section，技能的其余部分自动跟随。

## 许可证

MIT。可自由使用、修改、再分发。
