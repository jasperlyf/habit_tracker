import os
import json
from pathlib import Path

LOG_FILENAME = "organize_log.json"


def group_moves(moves, root_path):
    grouped = {}
    for src, dst in moves:
        rel_parts = dst.relative_to(root_path).parts
        current = grouped
        for part in rel_parts[:-1]:
            current = current.setdefault(part, {})
        current.setdefault("__files__", []).append(rel_parts[-1])
    return grouped


def print_tree(tree, root_path, indent=""):
    if indent == "":
        print("\nPreview of how files will be organized")
        print(f"Target Path: {root_path}\n")
        print(root_path)

    entries = [(k, v) for k, v in tree.items() if k != "__files__"]
    files = tree.get("__files__", [])

    for idx, (folder, subtree) in enumerate(entries):
        connector = "└── " if idx == len(entries) - 1 and not files else "├── "
        print(f"{indent}{connector}{folder}")
        subindent = indent + ("    " if connector == "└── " else "│   ")
        print_tree(subtree, root_path, subindent)

    for j, file in enumerate(files):
        file_connector = "└── " if j == len(files) - 1 else "├── "
        print(f"{indent}{file_connector}{file}")


def undo_last_organize(root_path):
    log_file = Path(root_path) / LOG_FILENAME
    if not log_file.exists():
        print("No log found to undo.")
        return

    with open(log_file, "r") as f:
        log_data = json.load(f)

    for entry in reversed(log_data):
        src = Path(entry["new"])
        dst = Path(entry["original"])
        if src.exists():
            dst.parent.mkdir(parents=True, exist_ok=True)
            src.rename(dst)

    log_file.unlink()
    print("Undo completed.")