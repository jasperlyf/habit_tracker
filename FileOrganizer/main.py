import shutil
import platform
from pathlib import Path
import json

from categories import CATEGORIES
from utils import print_tree, undo_last_organize, group_moves, LOG_FILENAME


def list_drives():
    system = platform.system()
    drives = []

    if system == "Windows":
        import string
        from ctypes import windll
        bitmask = windll.kernel32.GetLogicalDrives()
        for letter in string.ascii_uppercase:
            if bitmask & 1:
                drives.append((Path(f"{letter}:/"), f"{letter}:/"))
            bitmask >>= 1
    else:
        # macOS / Linux
        home = Path.home()
        drives.append((home, f"{home} (Home)"))
        volumes = Path("/Volumes")
        if volumes.exists():
            for p in volumes.iterdir():
                if p.is_dir():
                    drives.append((p, str(p)))
    return sorted(drives, key=lambda d: d[1].lower())


def list_user_folders():
    home = Path.home()
    folders = [p for p in home.iterdir() if p.is_dir() and not p.name.startswith('.')]
    return sorted(folders, key=lambda p: p.name.lower())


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

    grouped = group_moves(moves, root_path)
    print_tree(grouped, root_path)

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


# === Entry point ===
if __name__ == "__main__":
    drives = list_drives()
    folders = list_user_folders()

    print("\n=== Available Sources ===")
    index = 1

    print("\nDrives:")
    for drive, label in drives:
        print(f"{index}. {label}")
        index += 1

    print("\nUser Folders:")
    for folder in folders:
        print(f"{index}. {folder.name} ({folder})")
        index += 1

    print(f"\n{index}. Custom Path")
    custom_index = index
    index += 1

    print(f"{index}. Exit")
    exit_index = index

    choice = input("\nSelect a number: ").strip()

    if not choice.isdigit() or not (1 <= int(choice) <= exit_index):
        print("Invalid choice.")
        exit()

    choice = int(choice)
    if choice == exit_index:
        print("Goodbye 👋")
        exit()

    if choice <= len(drives):
        source_path = drives[choice - 1][0]
    elif choice <= len(drives) + len(folders):
        source_path = folders[choice - len(drives) - 1]
    else:
        custom_path = input("\nEnter full path: ").strip()
        source_path = Path(custom_path).expanduser()
        if not source_path.exists():
            print("Invalid path.")
            exit()

    print("\n1. Organize (Default)")
    print("2. Undo Last Organize")
    sub_choice = input("Select option [1]: ").strip()
    if sub_choice in ["", "1"]:
        organize_drive_root(source_path)
    elif sub_choice == "2":
        undo_last_organize(source_path)
    else:
        print("Invalid option.")