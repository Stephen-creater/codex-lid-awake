#!/usr/bin/env python3
from pathlib import Path
import re

root = Path(__file__).resolve().parents[1]
skill = root / "skills" / "codex-lid-awake"
text = (skill / "SKILL.md").read_text(encoding="utf-8")

assert text.startswith("---\n")
frontmatter = text.split("---\n", 2)[1]
assert re.search(r"^name: codex-lid-awake$", frontmatter, re.MULTILINE)
assert re.search(r"^description: .{80,}$", frontmatter, re.MULTILINE)
assert len(text.splitlines()) < 500

for relative in (
    "scripts/controller.sh",
    "scripts/configure-codex.sh",
    "scripts/install.sh",
    "scripts/uninstall.sh",
    "scripts/doctor.sh",
    "references/security.md",
    "references/troubleshooting.md",
):
    assert (skill / relative).is_file(), relative

print("skill structure validation passed")
