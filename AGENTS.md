# AGENTS.md — ErgeHash

> 只保留代码之外仍需判断的约束；架构与数据流以源码为准。命令在仓库根执行：`pnpm install`、`pnpm run tauri dev`、`pnpm run build`、`pnpm run tauri build`；Rust 检查与内联单元测试在 `src-tauri/` 下执行 `cargo check` / `cargo test`。

## 跨层契约
- 新增 Tauri command 必须在 `commands/<module>.rs` 定义并标注 `#[tauri::command]`、在 `lib.rs` 的 `invoke_handler` 注册、在 `services/api.ts` 加封装，三处缺一不可。
- Rust 字段写 `snake_case`，跨层序列化名用 camelCase 对齐 TS 类型（现有多词字段的结构体均标 `#[serde(rename_all = "camelCase")]`）；命令参数键在 JS 侧用 camelCase，由 Tauri 从 Rust 的 snake_case 转换；写错会让两端对不上（**建议后续脚本化**）。
- 哈希计算循环须轮询 `cancel_flag` / `pause_flag`，进度通过事件而非返回值下发。
- 同一概念在文档／数据库／代码必须同名；Tauri command 名用 `snake_case`，Rust 枚举变体用 `PascalCase`（**建议后续脚本化**）。
- 版本号须同步 `package.json`、`src-tauri/Cargo.toml`、`src-tauri/tauri.conf.json` 三处（**建议后续脚本化**）。
- 代码注释用中文，标识符、命令、变量名用英文。

## Git 与安全边界
- 新任务用 `git switch -c <phase 或 type>/<描述>` 从主分支切 feature 分支，不直接提交主分支（文档更新与用户批准的紧急修复除外）；每个小任务验证后立即 commit，大重构前先建 checkpoint。
- 工作区有未提交变更时先停下问用户（提交／stash／丢弃），禁止静默丢弃；合并 feature 分支优先 `--no-ff`，合并后删除分支。
- 未确认不得 `git push --force`、`git rebase`、`git reset --hard`、`git clean`，不得删除文件／目录／Git 历史。
- 只 `git add` 本次明确修改的文件，禁止 `git add .` / `-A` / `-u`；提交前逐条核对暂存区并与任务开始时的 `git status --short` 基线对照，不动他人改动，不执行波及整个工作区的命令；提交信息简洁说明变更意图。
- 修改密钥／CI、schema 或批量改数、全局依赖或系统／管理员操作、发布部署、真实付费、新框架／运行时／重大依赖或切换包管理器，均须停下说明影响及替代方案并经用户确认。
- 工作区改动被还原或丢失时先查 `git reflog`、`git stash list`、`git fsck --lost-found` 与 IDE 本地历史，报告后再恢复，不静默重建。

## 过程文档与交付
- `docs/.AI/` 下的过程文档只允许追加，不删除或改写历史条目；重要技术选择在 `decision-log.md` 顶部追加 DEC，冲突旧决策标 `superseded` + `superseded_by`；反复调试 bug 追加 `debug-log.md` 根因与方案，id 递增。
- 只做用户明确要求的变更，不主动扩大范围或重构未要求改动的代码；不创造新模式，项目已有约定优先，疑惑先读源码不猜；不虚构不存在的文件、路径、接口、命令、版本号或数据；不引入未声明依赖、不擅自更新版本，不改 lint／format／CI／构建配置（除非用户明确授权）；发现逻辑错误、需求冲突或信息不足先问，不顺手修改范围外问题；已否决的方案不再次推荐（除非用户明确要求重新评估）。
- 报告「完成」前把实际执行的验证结果如实写入过程文档；未实际执行验证不得声称「已完成」「已修复」或「已通过测试」。
