# fileorganizer/main.py
import shutil
import platform
from pathlib import Path
import json

from .categories import CATEGORIES
from .utils import print_tree, group_moves, undo_last_organize, LOG_FILENAME


def list_user_folders():
    home = Path.home()
    return [p for p in home.iterdir() if p.is_dir() and not p.name.startswith('.')]


def get_category(file_path):
    ext = file_path.suffix.lower()
    for category, subcats in CATEGORIES.items():
        if isinstance(subcats, dict):
            for sub, extensions in subcats.items():
                if ext in extensions:
                    return category, sub
        else:
            if ext in subcats:
                return category, None
    return "Other", None


def get_target_path(file_path, drive_root):
    category, subcat = get_category(file_path)
    if subcat:
        return Path(drive_root) / category / subcat / file_path.name
    return Path(drive_root) / category / file_path.name


def organize_drive_root(drive_path):
    root_path = Path(drive_path)
    moves = []
    for item in root_path.iterdir():
        if item.is_file():
            target_path = get_target_path(item, root_path)
            moves.append((item, target_path))
    if not moves:
        print("No files found in root to organize.")
        return

    grouped = group_moves(moves)
    print_tree(grouped)

    confirm = input("\nProceed with move? (y/n): ").strip().lower()
    if confirm != "y":
        print("Operation cancelled.")
        return

    log_data = []
    for src, dst in moves:
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.move(str(src), str(dst))
        log_data.append({"original": str(src), "new": str(dst)})

    with open(Path(drive_path) / LOG_FILENAME, "w") as log_file:
        json.dump(log_data, log_file, indent=2)
    print("Organize completed. Log saved for undo.")


if __name__ == "__main__":
    user_folders = list_user_folders()

    print("\nSelect a folder to organize:\n")
    for i, folder in enumerate(user_folders, start=1):
        print(f"{i}. {folder.name} ({folder})")

    choice = input("\nSelect a number: ").strip()
    if not choice.isdigit() or not (1 <= int(choice) <= len(user_folders)):
        print("Invalid choice.")
        exit()
    source_path = user_folders[int(choice) - 1]

    print("\n1. Organize (Default)")
    print("2. Undo Last Organize")
    sub_choice = input("Select option [1]: ").strip()
    if sub_choice in ["", "1"]:
        organize_drive_root(source_path)
    elif sub_choice == "2":
        undo_last_organize(source_path)
    else:
        print("Invalid option.")