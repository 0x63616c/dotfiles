#!/usr/bin/env python3
# chezmoi modify_ script for ~/.claude-{{ .profile }}/settings.json, rendered from home/.chezmoitemplates/claude-settings.py.
# Claude Code rewrites settings.json itself (/config, /model, "always allow", other tools' hooks), so this owns only the
# keys below and passes every other key through untouched. See README: Claude accounts.
import json
import os
import sys

PROFILE = "{{ .profile }}"
HOME = "{{ .home }}"
# Resolved: ~/.local/share/chezmoi is a link, and Claude stores the resolved path when it adds the marketplace.
PLUGIN_DIR = os.path.realpath("{{ .repo }}/claude-plugins")
MARKETPLACE = "dotfiles"  # claude-plugins/ in this repo, read in place (edits need no reinstall)

# Plugins on in every profile, then per profile. "<plugin>@dotfiles" lives in claude-plugins/; the rest are installed
# from their own marketplace. A dotfiles plugin missing from a profile's list is switched off there.
PLUGINS = {
    "shared": [
        "shared@dotfiles",
        "simple-view@dotfiles",
        "mattpocock-skills@claude-plugins-official",
        "rust-analyzer-lsp@claude-plugins-official",
        "swift-lsp@claude-plugins-official",
    ],
    "personal": ["personal@dotfiles", "tok-speed@dotfiles"],
    "vov": ["vov@dotfiles"],
}

# Plain keys, same in every profile.
SHARED = {
    "cleanupPeriodDays": 3650,  # keep session transcripts 10 years (default 30 days)
    "statusLine": {"type": "command", "command": HOME + "/.local/bin/claude-statusline", "refreshInterval": 30},
}
# Skills synced from the claude.ai account that vov work never uses: each costs listing tokens in every session and
# every subagent. "anthropic-skills:<name>": "off" removes one from the listing.
VOV_UNUSED_ACCOUNT_SKILLS = [
    "android-widget-builder", "built-in-browser", "chrome-browser", "computer-use", "deep-research", "docs", "docx",
    "google-workspace", "import-memory", "iphone-widget-builder", "morning", "pdf", "pptx", "skill-creator", "xlsx",
]
# Per-profile plain keys, layered over SHARED. A dict value is merged into the existing one, so keys Claude or another
# tool wrote there stay.
PROFILE_KEYS = {
    "personal": {},
    "vov": {
        "skillOverrides": {"anthropic-skills:" + name: "off" for name in VOV_UNUSED_ACCOUNT_SKILLS},
        # claude.ai connectors (Claude Docs): their tools and instructions load into every vov session unused.
        "env": {"ENABLE_CLAUDEAI_MCP_SERVERS": "false"},
    },
}

MARKETPLACES = {
    MARKETPLACE: {"source": {"source": "directory", "path": PLUGIN_DIR}},
}


def patch(data):
    for key, value in {**SHARED, **PROFILE_KEYS[PROFILE]}.items():
        existing = data.get(key)
        data[key] = {**existing, **value} if isinstance(value, dict) and isinstance(existing, dict) else value
    data["extraKnownMarketplaces"] = {**(data.get("extraKnownMarketplaces") or {}), **MARKETPLACES}
    wanted = PLUGINS["shared"] + PLUGINS[PROFILE]
    plugins = {k: v for k, v in (data.get("enabledPlugins") or {}).items() if not k.endswith("@" + MARKETPLACE)}
    data["enabledPlugins"] = {**plugins, **dict.fromkeys(wanted, True)}
    return data


src = sys.stdin.read()
try:
    data = json.loads(src) if src.strip() else {}
except json.JSONDecodeError as e:
    sys.exit(f"claude-settings ({PROFILE}): settings.json is not valid JSON ({e}); fix it before chezmoi apply")
if not isinstance(data, dict):
    sys.exit(f"claude-settings ({PROFILE}): settings.json is not a JSON object")

before = json.dumps(data, sort_keys=True)
patched = patch(data)
if json.dumps(patched, sort_keys=True) == before:
    sys.stdout.write(src)  # already correct: leave the file byte-for-byte as Claude wrote it
else:
    sys.stdout.write(json.dumps(patched, indent=2, ensure_ascii=False) + "\n")
