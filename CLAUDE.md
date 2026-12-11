# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 项目概览

ErgeHash（中文名：二哈，二哥的文件哈希检验工具）是一个文件哈希校验桌面工具（支持 SHA256 / MD5 / SHA1 / SHA512），功能包括单文件/批量校验、文件拖放、暂停/继续/取消、哈希缓存、结果导出（CSV/JSON/验证文件）、历史记录、中英文切换与明暗主题。

当前为 **Tauri 2** 版本（Tauri 2 + Rust 后端 + React 19 + TypeScript 前端），PyQt5 遗留代码（原 `src/`）已清理删除。

## 常用命令

所有命令在 `tauri-app/` 目录下执行：

```bash
cd tauri-app

pnpm install                            # 安装前端依赖
pnpm run tauri dev                       # 开发模式（启动 Vite:1420 + Rust 后端，热重载）
pnpm run dev                             # 仅启动前端 Vite（端口固定 1420）
pnpm run build                           # 前端类型检查(tsc) + 构建
pnpm run tauri build                     # 生产打包（NSIS 安装包）
```

- 打包产物：`tauri-app/src-tauri/target/release/bundle/nsis/ErgeHash_<version>_x64-setup.exe`；独立 exe 在 `src-tauri/target/release/erge_hash.exe`。
- Rust 侧可用 `cargo check` / `cargo test`（在 `src-tauri/` 下），当前无测试套件。
- 版本号（现 0.3.0）需同时同步 `package.json`、`src-tauri/Cargo.toml`、`src-tauri/tauri.conf.json` 三处。
- 仓库前端依赖由 **pnpm** 管理（`pnpm-lock.yaml`）；`tauri.conf.json` 的 `beforeDevCommand`/`beforeBuildCommand` 已指向 `pnpm`。`package-lock.json` 已移除。

## 架构

### Rust 后端（`tauri-app/src-tauri/`）

- `src/lib.rs`：应用入口。定义共享状态 `AppState` 并在 `tauri::Builder` 中 `manage()`，注册全部 Tauri commands 与 3 个插件（opener、dialog、clipboard-manager）。新增命令必须在此处 `invoke_handler` 中注册。
- `AppState` 字段：
  - `pause_flag` / `cancel_flag`：`Arc<AtomicBool>`，供哈希计算循环轮询。
  - `hash_cache`：`Arc<Mutex<HashMap<(u64, HashAlgorithm), String>>>`，缓存键为 `(文件大小, 算法)`，同大小同算法文件跳过重算。
  - `batch_results`：最近一次批量结果。
- `src/commands/`：按领域分模块
  - `hash.rs`：`calculate_hash`（8KB 分块读，逐块 `emit("hash-progress")`，检查取消标志）、`quick_calculate_hash`（>10MB 文件只读前 10MB）、`pause/resume/cancel_hash_calculation`。
  - `batch.rs`：`start_batch_validation` 在单个命令内顺序处理全部文件，逐文件 `emit("batch-file-complete")`，结束 `emit("batch-complete")`。
  - `config.rs`：`config.json` 与 `history.json`，存于 Tauri app data 目录（`app.path().app_data_dir()`）；历史最多 50 条，同路径同算法去重更新。
  - `export.rs`：CSV（UTF-8 BOM）、JSON、验证文件生成/导入。
  - `filesystem.rs`：`scan_directory`（`walkdir` 递归）、文件/文件夹/保存对话框。
- `src/models/types.rs`：`serde` 数据模型（`HashAlgorithm` 序列化为 `UPPERCASE`，如 `"SHA256"`）。

### 前端（`tauri-app/src/`）

- `services/api.ts`：所有 `invoke` 调用的唯一封装层 + 事件 `listen` 封装。新增后端命令时在此加对应函数。
- `services/types.ts`：TS 类型。注意：事件负载（payload）按 Rust `serde` 字段名（snake_case）原样下发，而 `types.ts` 目前用的是 camelCase（如 `payload.path` vs Rust 的 `file_path`），两者已不同步——涉及事件解析时以 Rust 结构体字段为准。
- `store/appStore.ts`：Zustand 全局状态（fileList、algorithm、theme、language、进度、结果文本等），UI 组件通过它读写状态。
- `App.tsx`：启动时从后端加载配置，注册 `hash-progress` / `batch-file-complete` / `batch-complete` 事件监听，并转发 `show-history` / `show-settings` / `show-quick-guide` / `clear-history` 自定义 window 事件。
- `components/`：`layout/`（MainLayout、MenuBar、Header、Sidebar、StatusBar）+ 功能区（FileList、HashVerification、ProgressSection、ResultSection）+ `dialogs/`（历史/设置/快速指南）+ `ui/`（shadcn 风格基础组件）。
- `hooks/useKeyboardShortcuts.ts`：`Ctrl+O` 打开文件、`Ctrl+B` 打开文件夹、`Ctrl+Q` 退出。
- `i18n/`：i18next，`zh.json` / `en.json`，默认中文。
- 技术栈：Vite（端口 1420，strict）、Tailwind CSS v4、React 19。暗色主题通过 `document.documentElement` 的 `dark` class 切换。

### 典型数据流

```
前端组件 → Zustand action → services/api.ts invoke() → Rust command（分块读文件、emit 事件）
                                                              ↓
UI 更新 ← App.tsx 事件监听（hash-progress / batch-*-complete）← Tauri event
```

## 开发约定

- 新增 Tauri command 需同时：① 在 `commands/<module>.rs` 定义并加 `#[tauri::command]`；② 在 `lib.rs` 的 `invoke_handler` 注册；③ 在 `services/api.ts` 加封装。Tauri 自动将 Rust 参数名 `snake_case` 转为 JS 侧 `camelCase`（如 `file_path` → `filePath`）。
- 哈希计算必须在循环中轮询 `cancel_flag` / `pause_flag`；进度通过事件而非返回值下发。
- 代码注释使用中文，标识符、命令、变量名使用英文。
- 迁移期的功能对照：PyQt `QThread` ↔ Rust `tokio` + 事件，`QFileDialog` ↔ Tauri dialog 插件，QSS ↔ Tailwind。

### 命名规范

- 数据库列名、Rust 字段名、TypeScript 类型字段名、JSON 字段名统一 `snake_case`。
- Tauri Command 名统一 `snake_case`；Rust 枚举变体用 `PascalCase`。
- 同一概念在文档/数据库/代码必须同名，禁止混用（如 `agent_id` vs `app_id`、`last_synced_at` vs `last_sync_at`）。

## Git 工作流

- **新任务从 `master` 切 feature 分支**，命名 `<phase>/<描述>` 或 `<type>/<描述>`；禁止直接提交 `master`（用户批准的紧急修复、文档/过程文档更新除外）。
- **每个小任务完成并验证后立即 commit**；大规模重构前先建 checkpoint commit。
- 合并 feature 分支优先 `--no-ff`，合并后删除分支。
- 开始新任务时若工作区有未提交变更，停下来询问用户（提交/stash/丢弃），禁止静默丢弃。
- 禁止 `git push --force`、`git rebase`、`git reset --hard`（见红线）。
- commit message 简洁说明变更意图。
- 用户说「丢失工作」：`git reflog` → `git stash list` → `git fsck --lost-found` → 检查 IDE 本地历史，报告后再恢复。

### 多窗口并行协作（强制）

> 用户可能同时打开多个窗口/会话，在同一仓库的同一工作区并行工作。未提交改动互相可见，误操作会覆盖或误提交他人工作。

- **commit 前只 `git add` 本次会话明确修改过的文件**，禁止 `git add .` / `-A` / `-u`。
- commit 前先 `git status --short` 逐条核对暂存区；他人的改动不得纳入本次 commit。
- 开始任务前记录 `git status --short` 基线；结束/提交前对照基线，新增他人改动保持原样。
- 不执行波及整个工作区的命令（`git checkout .` / `git stash` / `git reset` / `git clean` / `git stash pop/apply` 等）；确需时先确认工作区干净或与用户/其他窗口沟通。
- 发现工作区改动被还原/丢失：立即 `git reflog` → `git stash list`，找到 `pre-*-stash` 等 stash 记录，向用户报告后再恢复，禁止静默重建。

## 过程文档 — 只追加

AI 读的过程文档位于 `docs/.AI/`，**只允许追加，不允许删除或改写历史条目**。

- **decision-log.md**：偏离 PRD 或重要技术选择时在顶部追加 DEC 条目；与已有 active 决策冲突时旧决策标 `superseded` + `superseded_by`。
- **debug-log.md**：追加反复调试的 bug 记录，含根因分析和修复方案，id 递增。

### 收尾同步（强制）

每完成一次任务（含小任务、bug 修复、阶段性功能），在报告"完成"前必须同步执行：

1. 涉及技术决策或偏离规格 → `docs/.AI/decision-log.md` 顶部追加 DEC；冲突时旧决策标 superseded。
2. 涉及反复调试的 bug → `docs/.AI/debug-log.md` 追加条目（根因 + 修复方案，id 递增）。
3. 验证结果（`cargo test` / `pnpm run build` / `cargo check`）如实写入过程文档；未实际执行验证不得声称"已完成"。

未完成收尾同步前，不得声称任务"已完成"。

## 红线

以下操作必须停下，说明原因、影响范围和可替代低风险方案，等待用户明确确认后再继续：

1. 删除文件、目录、Git 历史。
2. 修改 `.env`、密钥、token、账号凭据、CI 配置。
3. 数据库 schema 变更、数据迁移、清空或批量改写数据。
4. `git push --force`、`git rebase`、`git reset --hard` 等高危 Git 操作。
5. 安装全局依赖、修改系统配置、管理员权限操作。
6. 发布、部署、上传文章/视频、发布包等对外生效操作。
7. 向外部 API 发起真实付费请求；优先 dry-run / mock / 沙箱。
8. 引入新框架、新运行时、重大第三方依赖，或切换包管理器。

### 编码红线

- 只做用户明确要求的变更，不主动扩大范围；不主动重构未要求改动的代码。
- 不创造新模式；项目已有约定优先，疑惑时先读源码，不要猜。
- 发现逻辑错误、需求冲突或方向不确定时，先确认用户意图再修改。
- 不引入未声明依赖，不擅自更新版本；不修改 lint/format/CI/构建配置，除非用户明确授权。
- 信息不足时停止并说明缺口，不猜路径、变量名、文件结构或技术决策。
- 严禁虚构不存在的文件、路径、函数、变量、配置项、命令、版本号或数据。
- 已否决的方案不得再次推荐（除非用户明确要求重新评估）。
- 发现范围外 bug/坏味道/风险只在最后报告，不顺手修改（除非用户说"顺便修一下"）。
- 未实际执行验证，不得声称"已完成""已修复""已通过测试"。
