# 宠物授权轻量提示音 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 删除旧 4.5GB 人声克隆项目，并在每次真实 Codex `PermissionRequest` 中通过桌面会话播放一次 macOS 系统 `Ping.aiff`。

**Architecture:** 个人插件的命令钩子只创建匿名空触发文件；登录用户 LaunchAgent 运行系统 Python 小脚本，合并同一批触发并调用一次 `/usr/bin/afplay /System/Library/Sounds/Ping.aiff`。安装器先卸载旧 LaunchAgent、删除旧重型项目，再安装轻量服务和插件。

**Tech Stack:** macOS LaunchAgent、系统 Python 3、Zsh、Codex personal plugin hooks、Python `unittest`、系统 `afplay`。

## Global Constraints

- 不使用音色克隆、AI 模型、录音副本或现场语音生成。
- 不创建虚拟环境、不安装第三方包、不联网。
- 每次真实授权只播放一次系统 `Ping.aiff`。
- 钩子不读取或保存授权内容，不批准、拒绝或修改授权。
- 用户文件为 KB 级；常驻内存目标低于 50MB，安装后实测。
- 删除旧项目之前必须在桌面会话成功卸载旧 LaunchAgent。
- 保留两份微信原始 M4A、《规矩文档》和《踩坑日志》。
- 最终验收必须由用户在真实授权弹窗中亲耳确认。

---

## File Map

- `scripts/light_sound_service.py`：合并匿名触发并播放一次系统音。
- `tests/test_light_sound_service.py`：服务合并与单次播放测试。
- `plugin-source/light-permission-sound/scripts/permission-request.sh`：只创建匿名空文件。
- `plugin-source/light-permission-sound/tests/test_permission_hook.py`：验证钩子不泄露 stdin。
- `plugin-source/light-permission-sound/.codex-plugin/hooks.json`：`PermissionRequest` 声明。
- `plugin-source/light-permission-sound/.codex-plugin/plugin.json`：插件清单。
- `launchagent/com.xiaoyao.codex.light-permission-sound.plist`：系统 Python 服务。
- `安装轻量授权提示音.command`：清理旧项目并安装、试听新方案。

### Task 1: 轻量声音服务

**Files:**
- Create: `tests/test_light_sound_service.py`
- Create: `scripts/light_sound_service.py`

**Interfaces:**
- Produces: `process_pending(queue_dir: Path, play: Callable, sound: Path) -> int`；一批一个或多个触发只调用一次 `play(sound)`。

- [ ] **Step 1: 写失败测试**

```python
def test_multiple_triggers_play_once(tmp_path):
    queue = tmp_path / "queue"
    queue.mkdir()
    for n in range(3):
        (queue / f"permission-{n}").touch()
    calls = []
    count = process_pending(queue, calls.append, Path("/System/Library/Sounds/Ping.aiff"))
    assert count == 3
    assert calls == [Path("/System/Library/Sounds/Ping.aiff")]
    assert list(queue.iterdir()) == []
```

- [ ] **Step 2: 运行 `/usr/bin/python3 -m unittest tests/test_light_sound_service.py -v`**

Expected: FAIL，模块不存在。

- [ ] **Step 3: 实现服务**

```python
def process_pending(queue_dir, play=play_sound, sound=SOUND):
    triggers = sorted(p for p in queue_dir.glob("permission-*") if p.is_file())
    if not triggers:
        return 0
    play(sound)
    for trigger in triggers:
        trigger.unlink(missing_ok=True)
    return len(triggers)
```

`main()` 每 0.1 秒轮询一次，使用 `/usr/bin/afplay`，不导入第三方包。

- [ ] **Step 4: 重跑服务测试**

Expected: 多触发合并、单触发一次、空队列零播放共 3 项 PASS。

- [ ] **Step 5: 提交 `feat: add lightweight desktop sound service`**

### Task 2: 匿名授权钩子插件

**Files:**
- Create: `plugin-source/light-permission-sound/scripts/permission-request.sh`
- Create: `plugin-source/light-permission-sound/tests/test_permission_hook.py`
- Create: `plugin-source/light-permission-sound/.codex-plugin/hooks.json`
- Create: `plugin-source/light-permission-sound/.codex-plugin/plugin.json`

**Interfaces:**
- Consumes: `PermissionRequest` stdin；测试通过 `LIGHT_SOUND_QUEUE_DIR` 覆盖目录。
- Produces: 一个内容为空、名称不含授权详情的 `permission-*` 文件。

- [ ] **Step 1: 写失败测试**

```python
def test_hook_creates_empty_anonymous_trigger(tmp_path):
    env = {**os.environ, "LIGHT_SOUND_QUEUE_DIR": str(tmp_path)}
    secret = "do-not-store-this-command"
    subprocess.run(["/bin/zsh", str(HOOK)], input=secret, text=True, env=env, check=True)
    files = list(tmp_path.glob("permission-*"))
    assert len(files) == 1
    assert files[0].read_bytes() == b""
    assert secret not in files[0].name
```

- [ ] **Step 2: 运行钩子测试并确认脚本不存在而失败**

- [ ] **Step 3: 实现钩子**

```zsh
#!/bin/zsh
set -u
QUEUE_DIR="${LIGHT_SOUND_QUEUE_DIR:-/Users/xiaoyao/Desktop/codex 工作元/宠物授权轻量提示音_20260712/runtime/queue}"
umask 077
/bin/mkdir -p "$QUEUE_DIR" || exit 0
/usr/bin/mktemp "$QUEUE_DIR/permission-XXXXXXXX" >/dev/null || true
exit 0
```

- [ ] **Step 4: 写插件清单与 hooks.json**

钩子命令固定为 `/bin/zsh "${PLUGIN_ROOT}/scripts/permission-request.sh"`。

- [ ] **Step 5: 重跑钩子测试与插件校验并提交 `feat: add anonymous permission hook plugin`**

### Task 3: LaunchAgent 与安装器

**Files:**
- Create: `launchagent/com.xiaoyao.codex.light-permission-sound.plist`
- Create: `tests/test_install_assets.py`
- Create: `安装轻量授权提示音.command`

**Interfaces:**
- Produces: 新 LaunchAgent、已启用插件、已删除旧项目。

- [ ] **Step 1: 写失败测试**

断言 plist 使用 `/usr/bin/python3`；安装器先 `bootout` 旧服务再 `rm -rf` 旧目录；所有资产不包含 `pip`、`venv`、`huggingface`、`mlx`。

- [ ] **Step 2: 运行资产测试并确认因文件不存在而失败**

- [ ] **Step 3: 创建 plist**

`ProgramArguments` 为系统 Python 和固定服务脚本；设置 `RunAtLoad=true`、`KeepAlive=true`、`ProcessType=Background`。

- [ ] **Step 4: 创建安装器**

顺序为：卸载并验证旧服务停止；删除旧项目与旧 plist；复制新 plist；安装个人插件；启动新服务；创建一次独立触发；显示项目大小和服务 RSS。不得更改系统音量。

- [ ] **Step 5: 运行 unittest、`plutil -lint`、`zsh -n`**

Expected: 全部 PASS/OK。

- [ ] **Step 6: 提交 `feat: install lightweight permission sound`**

### Task 4: 桌面安装与真实验收

- [ ] **Step 1: 用户双击 `安装轻量授权提示音.command`**

Expected: 先删除旧 4.5GB 项目，再播放一次 `Ping` 独立试听。

- [ ] **Step 2: 核验无旧目录、无 models、无 `.venv`、无 M4A，项目为 KB 级**

- [ ] **Step 3: 核验 LaunchAgent running、插件 installed/enabled、RSS 小于 50MB**

- [ ] **Step 4: 发起真实安全授权请求**

Expected: 用户在授权弹窗出现时亲耳听到一次 `Ping`。

- [ ] **Step 5: 只有用户明确说听到后，才在《踩坑日志》记录验收通过**
