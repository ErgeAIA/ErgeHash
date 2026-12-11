# AGENTS.md — ErgeHash

> 只保留代码之外仍需判断的约束；命令、架构与数据流以源码为准。常用命令在仓库根执行：`pnpm install`、`pnpm run tauri dev`（Vite 端口 1431）、`pnpm run build`、`pnpm run tauri build`；Rust 检查在 `src-tauri/` 下执行 `cargo check` / `cargo test`（当前无测试套件）。

## 跨层契约
- 新增 Tauri command 必须在 `commands/<module>.rs` 定义并标注 `#[tauri::command]`、在 `lib.rs` 的 `invoke_handler` 注册、在 `services/api.ts` 加封装，三处缺一不可。
- 事件负载以 Rust `serde` 字段名为准；哈希计算循环须轮询 `cancel_flag` / `pause_flag`，进度通过事件而非返回值下发。
- 同一概念在文档／数据库／代码必须同名；Rust 字段、TS 字段与 JSON 字段统一 `snake_case`，Tauri command 用 `snake_case`，Rust 枚举变体用 `PascalCase`（**建议后续脚本化**）。
- 版本号须同步 `package.json`、`src-tauri/Cargo.toml`、`src-tauri/tauri.conf.json` 三处（**建议后续脚本化**）。
- 代码注释用中文，标识符、命令、变量名用英文；迁移期不恢复已清理的 PyQt5 实现。

## Git 与安全边界
- 新任务用 `git switch -c` 从主分支切 feature 分支，不直接提交主分支；合并 `--no-ff` 后删分支，合并主分支须用户确认。
- 未确认不得 `git push --force`、`git rebase`、`git reset --hard`、`git clean`，不得删除文件／目录／Git 历史；自动推送须另行授权。
- 只 `git add` 本次明确修改的文件，禁止 `git add .` / `-A` / `-u`；提交前逐条核对暂存区，不动他人改动，不执行波及整个工作区的命令。
- 修改密钥／CI、schema 或批量改数、全局依赖或系统／管理员操作、发布部署、真实付费、新重大依赖或切换包管理器，均须停下说明影响及替代方案并经用户确认。
- 工作丢失时先查 `git reflog`、`git stash list`、`git fsck --lost-found` 与 IDE 本地历史，报告后再恢复，不静默重建。

## 过程文档与交付
- `docs/.AI/decision-log.md`、`docs/.AI/debug-log.md` 只追加；重要技术选择在顶部追加 DEC，冲突旧决策标 `superseded` + `superseded_by`，反复调试 bug 追加根因与方案。
- 只做用户明确要求的变更，不创造新模式、不虚构文件或接口；发现需求冲突或信息不足先问，不顺手修改范围外问题。
- 报告前如实记录实际执行的验证；未实际执行验证不得声称「已完成」「已修复」或「已通过测试」。
