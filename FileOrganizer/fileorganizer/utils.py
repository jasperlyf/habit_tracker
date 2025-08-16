# fileorganizer/utils.py
import os
import shutil
import json
from pathlib import Path
from collections import defaultdict

CYAN = "\033[96m"
WHITE = "\033[97m"
BOLD = "\033[1m"
RESET = "\033[0m"

LOG_FILENAME = ".organizer_log.json"


def print_tree(grouped_moves):
    def print_branch(children, indent=""):
        for name, sub in sorted(children.items()):
            if isinstance(sub, dict):
                print(f"{indent}{CYAN}{name}{RESET}/")
                print_branch(sub, indent + "    ")
            else:
                for file in sorted(sub):
                    print(f"{indent}{WHITE}{file}{RESET}")
    print(f"\n{BOLD}[Preview of moves]{RESET}")
    for root, structure in grouped_moves.items():
        print(f"{BOLD}{root}{RESET}/")
        print_branch(structure, "    ")


def group_moves(moves):
    tree = defaultdict(lambda: defaultdict(dict))
    for src, dst in moves:
        dst_parts = dst.relative_to(dst.anchor).parts
        root_key = f"{dst.anchor}{dst_parts[0]}"
        node = tree[root_key]
        for part in dst_parts[1:-1]:
            node = node.setdefault(part, {})
        node.setdefault("files", []).append(dst.name)
    return tree


def remove_empty_dirs(path):
    for dirpath, dirnames, filenames in os.walk(path, topdown=False):
        if not dirnames and not filenames:
            try:
                Path(dirpath).rmdir()
            except OSError:
                pass


def undo_last_organize(drive_path):
    log_path = Path(drive_path) / LOG_FILENAME
    if not log_path.exists():
        print("No log found to undo.")
        return
    with open(log_path, "r") as log_file:
        moves = json.load(log_file)
    for move in moves:
        src, dst = Path(move["new"]), Path(move["original"])
        dst.parent.mkdir(parents=True, exist_ok=True)
        if src.exists():
            shutil.move(str(src), str(dst))
    log_path.unlink()
    remove_empty_dirs(drive_path)
    print("Undo completed and empty folders removed.")