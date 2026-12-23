#!/usr/bin/env python3
"""Validate setlist YAML files against schema/setlist.schema.json.

Usage:
    python scripts/validate.py examples/gottesdienst.yaml [more.yaml ...]

Exit code 0 = all files valid, 1 = validation errors, 2 = file unreadable.
"""
import argparse
import json
import sys
from pathlib import Path

import yaml
from jsonschema import Draft202012Validator

DEFAULT_SCHEMA = Path(__file__).resolve().parent.parent / "schema" / "setlist.schema.json"


class _Loader(yaml.SafeLoader):
    """SafeLoader that keeps dates (2026-09-13) as plain strings, like the template does."""


_Loader.yaml_implicit_resolvers = {
    first_char: [(tag, rx) for tag, rx in resolvers if tag != "tag:yaml.org,2002:timestamp"]
    for first_char, resolvers in yaml.SafeLoader.yaml_implicit_resolvers.items()
}


def line_of(node, path):
    """1-based line number of the node at `path`; falls back to the nearest existing parent."""
    for key in path:
        if isinstance(node, yaml.MappingNode):
            child = next((v for k, v in node.value if k.value == key), None)
        elif isinstance(node, yaml.SequenceNode) and isinstance(key, int) and key < len(node.value):
            child = node.value[key]
        else:
            child = None
        if child is None:
            break
        node = child
    return node.start_mark.line + 1


def format_path(path):
    """Render a JSON path like schedule[0].song.title."""
    out = ""
    for part in path:
        out += f"[{part}]" if isinstance(part, int) else (f".{part}" if out else str(part))
    return out or "(root)"


def semantic_warnings(data):
    """Things that are schema-valid but probably unintended."""
    warnings = []
    schedule = data.get("schedule") or []
    if not any(isinstance(e, dict) and "song" in e for e in schedule):
        warnings.append(("schedule", "The schedule contains no song."))
    for i, entry in enumerate(schedule):
        song = entry.get("song") if isinstance(entry, dict) else None
        if isinstance(song, dict) and not song.get("structure"):
            warnings.append((f"schedule[{i}].song.structure", "Song has no structure."))
    return warnings


def check_file(path, validator):
    """Validate one file, print findings, and return its exit code."""
    try:
        text = Path(path).read_text(encoding="utf-8")
        root = yaml.compose(text, Loader=_Loader)
        data = yaml.load(text, Loader=_Loader)
    except (OSError, yaml.YAMLError) as exc:
        print(f"{path}: cannot read file - {exc}", file=sys.stderr)
        return 2
    if not isinstance(data, dict):
        print(f"{path}: the root must be a mapping with `metadata` and `schedule`.", file=sys.stderr)
        return 1

    errors = sorted(validator.iter_errors(data), key=lambda e: line_of(root, e.absolute_path))
    for err in errors:
        where = format_path(err.absolute_path)
        print(f"{path}:{line_of(root, err.absolute_path)}: {where}: {err.message}")
    if not errors:  # warnings only for a valid structure (avoids follow-up noise)
        for where, message in semantic_warnings(data):
            print(f"{path}: warning: {where}: {message}")
        print(f"{path}: OK")
    return 1 if errors else 0


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("files", nargs="+", help="YAML files to validate")
    parser.add_argument("--schema", default=DEFAULT_SCHEMA, type=Path, help="path to the JSON schema")
    args = parser.parse_args()

    validator = Draft202012Validator(json.loads(args.schema.read_text(encoding="utf-8")))
    codes = [check_file(f, validator) for f in args.files]
    sys.exit(max(codes))


if __name__ == "__main__":
    main()
