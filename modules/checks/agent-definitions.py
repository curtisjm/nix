import json
import os
import tomllib
from pathlib import Path

import yaml

clients = Path(os.environ["clients"])
for name, spec in json.loads(Path(os.environ["definitions"]).read_text()).items():
    prompt = Path(spec["prompt"]).read_text()
    metadata = {"name": name, "description": spec["description"]}
    claude = clients / ".claude/agents" / f"{name}.md"
    codex = clients / ".codex/agents" / f"{name}.toml"
    assert claude.is_file() == ("claude" in spec), name
    assert codex.is_file() == ("codex" in spec), name
    if claude.is_file():
        start, header, body = claude.read_text().split("---\n", 2)
        assert not start and body.strip() == prompt.strip(), name
        assert yaml.safe_load(header) == metadata | spec["claude"], name
    if codex.is_file():
        assert tomllib.loads(codex.read_text()) == {
            **metadata,
            "developer_instructions": prompt,
        }, name
