"""Install shared workflows without replacing unrelated skills or client settings."""

import json
import os
import runpy
import subprocess
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parents[1]
source = root / "skills"
ai = root / "modules/home/lucas/ai"
home = Path.home()
base = home / ".local/share/agent-workflows"
state = base / "windows.json"


def junction(path, target):
    path.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        [
            "powershell.exe",
            "-NoProfile",
            "-NonInteractive",
            "-Command",
            (
                "$ErrorActionPreference='Stop'; New-Item -ItemType Junction "
                "-Path $env:LINK_PATH -Target $env:LINK_TARGET | Out-Null"
            ),
        ],
        env={**os.environ, "LINK_PATH": str(path), "LINK_TARGET": str(target)},
        check=True,
    )


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
        tmp.write(text.encode())
    os.replace(tmp.name, path)


def main():
    old = json.loads(state.read_bytes()) if state.exists() else {}
    files = {}
    links = {base / "skills": source}
    for skill in source.iterdir():
        if not (skill / "SKILL.md").is_file():
            continue
        links[home / ".agents/skills" / skill.name] = skill
        claude = home / ".claude/skills" / skill.name
        policy = skill / "agents/openai.yaml"
        if policy.exists() and "allow_implicit_invocation: false" in policy.read_text(
            encoding="utf-8"
        ):
            # Claude needs different frontmatter. Link the supporting directories.
            generated = base / "claude" / skill.name
            links[claude] = generated
            for child in skill.iterdir():
                if child.is_dir():
                    links[generated / child.name] = child
                else:
                    text = child.read_text(encoding="utf-8")
                    if child.name == "SKILL.md":
                        text = text.replace(
                            "---\n", "---\ndisable-model-invocation: true\n", 1
                        )
                    files[generated / child.name] = text
        else:
            links[claude] = skill

    launcher = base / "wiki-start.py"
    files[launcher] = """import os
import runpy
from pathlib import Path

os.environ["GIT_TERMINAL_PROMPT"] = "0"
os.environ["GCM_INTERACTIVE"] = "never"
runpy.run_path(str(Path(__file__).parent / "skills/wiki/scripts/start.py"), run_name="__main__")
"""
    command = f"python -X utf8 {launcher.as_posix()}"
    if " " in str(launcher):
        command = f'python -X utf8 "{launcher.as_posix()}"'
    context = (
        (ai / "context.md")
        .read_text(encoding="utf-8")
        .replace("~/.local/share/agent-workflows/wiki-start", command)
    )
    group = json.loads((ai / "session-hook.json").read_bytes())
    group["hooks"][0].update(command=command + " --hook", timeout=60)
    codex = Path(os.environ.get("CODEX_HOME") or home / ".codex")
    files[codex / "AGENTS.md"] = files[home / ".claude/CLAUDE.md"] = context
    previous = {Path(k): v for k, v in old.get("files", {}).items()}
    owned = {Path(k): Path(v) for k, v in old.get("links", {}).items()}
    for path in previous.keys() | files.keys():
        if path.exists() and path.read_text(encoding="utf-8") not in (
            previous.get(path),
            files.get(path),
        ):
            raise ValueError(f"preserve local edits before installing: {path}")
    for path in owned.keys() | links.keys():
        if os.path.lexists(path) and (
            not path.lstat().st_reparse_tag
            or path.resolve() not in (owned.get(path), links.get(path))
        ):
            raise ValueError(f"unmanaged skill at {path}")
    for path, target in owned.items():
        if links.get(path) != target and os.path.lexists(path):
            path.rmdir()
    for path in previous.keys() - files.keys():
        path.unlink(missing_ok=True)
    for target in links.values():
        if target.parent == base / "claude":
            target.mkdir(parents=True, exist_ok=True)
    for path, target in links.items():
        if not os.path.lexists(path):
            junction(path, target)
    for path, text in files.items():
        if not path.exists() or path.read_bytes() != text.encode():
            write(path, text)
    install = runpy.run_path(str(ai / "install-hooks.py"))["install"]
    for settings in (codex / "hooks.json", home / ".claude/settings.json"):
        install(settings, group, old.get("group"))
    write(
        state,
        json.dumps(
            {
                "files": {str(k): v for k, v in files.items()},
                "links": {str(k): str(v) for k, v in links.items()},
                "group": group,
            },
            indent=2,
        ),
    )


if __name__ == "__main__":
    main()
