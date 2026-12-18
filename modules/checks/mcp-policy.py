import json
from pathlib import Path
import sys
import tomllib


PERSONAL = {"convex", "vercel"}
WORK = {"asana", "attio", "granola", "posthog", "slack"}
GROUPS = {"shared": {"linear"}, "personal": PERSONAL, "work": WORK}
HOSTS = {
    "thinkpad": {"shared", "personal", "work"},
    "mbp": {"shared", "personal", "work"},
    "office-server": {"shared", "work"},
    "home-server": {"shared", "personal"},
    "shared-default": set(),
    "exclude-wins": {"personal"},
}


def read_json(path):
    return json.loads(Path(path).read_text())


def check(host, files):
    groups = set(files["groups"])
    assert groups == HOSTS[host], f"{host} has unexpected groups {groups}"
    selected = {"linear"}.union(*(GROUPS[group] for group in groups), files["include"])
    selected.difference_update(files["exclude"])

    requirements = tomllib.loads(Path(files["requirements"]).read_text())
    assert requirements["features"]["apps"] is False, f"{host} permits Codex apps"
    codex = tomllib.loads(Path(files["codex"]).read_text())
    assert codex["features"]["apps"] is False, f"{host} enabled Codex apps"
    grok = tomllib.loads(Path(files["grok"]).read_text())
    assert grok["compat"]["claude"]["agents"] is False
    for vendor in ("claude", "cursor"):
        assert grok["compat"][vendor]["mcps"] is False, f"{host} Grok imports {vendor} servers"
    claude = read_json(files["claudeSettings"])
    assert claude["disableClaudeAiConnectors"] is True, f"{host} enabled Claude connectors"
    assert claude["syncClaudeAiPlugins"] is False, f"{host} enabled Claude plugin sync"

    plugin = files["claudePlugin"]
    manifest = Path(plugin, ".mcp.json") if plugin else None
    servers = {
        "Claude": read_json(manifest)["mcpServers"] if manifest and manifest.exists() else {},
        "Codex": codex.get("mcp_servers", {}),
        "Grok": grok.get("mcp_servers", {}),
        "Antigravity": read_json(files["antigravity"])["mcpServers"] if files["antigravity"] else {},
    }
    expected = {
        "Claude": selected,
        "Codex": selected - {"slack"},
        "Grok": selected - {"slack"},
        "Antigravity": selected - {"slack", "vercel"},
    }
    for client, entries in servers.items():
        diff = entries.keys() ^ expected[client]
        assert not diff, f"{host} {client} unexpected or missing servers {sorted(diff)}"
        for name, entry in entries.items():
            if name == "convex":
                target = {"command": "npx", "args": ["--no-install", "convex", "mcp", "start"]}
            else:
                url = {
                    "linear": "https://mcp.linear.app/mcp",
                    "asana": "https://mcp.asana.com/v2/mcp",
                    "attio": "https://mcp.attio.com/mcp",
                    "granola": "https://mcp.granola.ai/mcp",
                    "posthog": "https://mcp.posthog.com/mcp",
                    "slack": "https://mcp.slack.com/mcp",
                    "vercel": "https://mcp.vercel.com",
                }[name]
                target = {"serverUrl" if client == "Antigravity" else "url": url}
            if client == "Claude":
                target["type"] = "stdio" if name == "convex" else "http"
            if name == "slack":
                target["oauth"] = {"clientId": "1601185624273.8899143856786", "callbackPort": 3118}
            assert entry == target, f"{host} {client} invalid registration for {name}"
    print(f"{host} verified {', '.join(sorted(selected))}")


for name, case in read_json(sys.argv[1]).items():
    check(name, case)
