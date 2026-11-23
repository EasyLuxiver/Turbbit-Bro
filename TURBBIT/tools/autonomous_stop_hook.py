#!/usr/bin/env python3
"""Stop hook for the TURBBIT autonomous art window.

Blocks the end of a turn until the deadline / done flag, unless explicitly
paused or disabled. Fails open: any parse or filesystem problem allows stop.
"""

from __future__ import annotations

import json
import os
import sys
from datetime import datetime, timedelta
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_STATE = PROJECT_ROOT / "docs" / "reports" / "ai_art_completion" / "AUTONOMOUS-STATE.json"


def _load_state() -> dict:
    raw = os.environ.get("TURBBIT_AUTONOMOUS_STATE")
    path = Path(raw) if raw else DEFAULT_STATE
    try:
        with path.open("r", encoding="utf-8") as fh:
            data = json.load(fh)
        return data if isinstance(data, dict) else {}
    except Exception:
        return {}


def _hook_cwd() -> Path:
    try:
        raw = sys.stdin.read() if not sys.stdin.isatty() else ""
        data = json.loads(raw) if raw.strip() else {}
        value = data.get("cwd")
        if isinstance(value, str) and value:
            return Path(value).resolve()
    except Exception:
        pass
    return Path.cwd().resolve()


def _inside_project(cwd: Path) -> bool:
    try:
        cwd.relative_to(PROJECT_ROOT.resolve())
        return True
    except ValueError:
        return False


def _parse_time(value: object) -> datetime | None:
    if not isinstance(value, str) or not value.strip():
        return None
    text = value.strip().replace("Z", "+00:00")
    try:
        dt = datetime.fromisoformat(text)
    except ValueError:
        return None
    if dt.tzinfo is None:
        dt = dt.astimezone()
    return dt


def _allow() -> None:
    # No decision -> normal stop.
    raise SystemExit(0)


def main() -> None:
    try:
        state = _load_state()
        if not state:
            _allow()

        # 这个脚本也会被注册到用户级 settings（保证新项目级 settings 一定能被加载）；
        # 只有当前工作目录在 TURBBIT 内才拦，别的项目一律放行。
        if not _inside_project(_hook_cwd()):
            _allow()

        if state.get("done") is True or state.get("paused") is True or state.get("disabled") is True:
            _allow()

        for marker in ("AUTONOMOUS-OFF", "AUTONOMOUS-PAUSE"):
            if (PROJECT_ROOT / marker).exists():
                _allow()

        deadline = _parse_time(state.get("deadline"))
        if deadline is None:
            _allow()

        now = datetime.now().astimezone()
        if now >= deadline:
            _allow()

        started = _parse_time(state.get("started_at"))
        # Safety valve: a malformed/far-future state must not trap the session.
        if started is not None and deadline - started > timedelta(hours=14):
            _allow()

        block = state.get("current_block", "?")
        task = state.get("current_task", "")
        remaining = deadline - now
        mins = max(0, int(remaining.total_seconds() // 60))
        reason = (
            f"自主窗口仍在进行（截止 {deadline.strftime('%H:%M')}，剩余约 {mins} 分钟）。"
            f"当前 Block {block}：{task}。继续执行下一个可验证的小步骤，更新 "
            f"docs/reports/ai_art_completion/AUTONOMOUS-STATE.json；不要停在进度汇报，"
            f"不要请求确认，不要提交 Git/导出。只有真实阻断才允许停；急停可在项目根目录"
            f"创建 AUTONOMOUS-OFF 或把 state 的 paused 改为 true。"
        )
        sys.stdout.write(json.dumps(
            {"decision": "block", "reason": reason},
            ensure_ascii=True,
        ))
        sys.stdout.write("\n")
        raise SystemExit(0)
    except SystemExit:
        raise
    except Exception:
        # Fails open: never trap the user because of a hook bug.
        raise SystemExit(0)


if __name__ == "__main__":
    main()
