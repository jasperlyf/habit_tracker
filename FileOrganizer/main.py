import os
from pathlib import Path
from utils import get_category, record_log, group_moves, print_tree


# === Explorer ===
def explorer(path: Path):
    while True:
        if not path.exists():
            print(f"Path does not exist: {path}")
            return

        # Subdirectories (skip hidden, sorted alphabetically)
        entries = [p for p in path.iterdir() if p.is_dir() and not p.name.startswith(".")]
        entries.sort(key=lambda p: p.name.lower())

        print(f"\nCurrently exploring: {path}\n")
        for i, e in enumerate(entries, start=1):
            print(f"{i}. {e.name}")

        print("-" * 30)
        print("O. Organize this folder")
        print("B. Back")
        print("Q. Quit")

        choice = input("\nSelect option: ").strip().lower()
        if choice == "q":
            exit(0)
        elif choice == "b":
            return
        elif choice == "o":  # Only allow "O" to organize current folder
            organize(path)
        else:
            try:
                idx = int(choice)
                if 1 <= idx <= len(entries):
                    explorer(entries[idx - 1])
                else:
                    print("Invalid choice.")
            except ValueError:
                print("Invalid input.")


# === Organize ===
def organize(root_path: Path):
    home = Path.home()
    if root_path == home:
        print("⚠️ Organizing the home folder is not allowed.")
        return

    moves = []
    for item in root_path.iterdir():
        # Only files, skip hidden files
        if item.is_file() and not item.name.startswith("."):
            category, subcat = get_category(item)
            if category is None:
                continue

            dst_dir = root_path / category
            if subcat:
                dst_dir = dst_dir / subcat
            dst_dir.mkdir(parents=True, exist_ok=True)
            dst = dst_dir / item.name
            moves.append((item, dst))

    if not moves:
        print("No files to organize here.")
        return

    grouped = group_moves(moves, root_path)
    print("\nPreview of how files will be organized")
    print(f"Target Path: {root_path}\n")
    print_tree(grouped, root_path)

    confirm = input("\nProceed with organization? (y/n): ").strip().lower()
    if confirm == "y":
        for src, dst in moves:
            src.replace(dst)
        record_log(moves, root_path)
        print("Organization complete.")
    else:
        print("Operation cancelled.")


# === Main menu ===
def main_menu():
    while True:
        home = Path.home()
        volumes = Path("/Volumes")

        # Drives (skip hidden, sort alphabetically)
        drives = []
        if volumes.exists():
            drives = [p for p in volumes.iterdir() if p.is_dir() and not p.name.startswith(".")]
            drives.sort(key=lambda p: p.name.lower())

        # User home subfolders (skip hidden, sort alphabetically)
        user_folders = [
            p for p in home.iterdir()
            if p.is_dir() and not p.name.startswith(".")
        ]
        user_folders.sort(key=lambda p: p.name.lower())

        print("\nChoose a starting point:\n")

        # Drives
        if drives:
            print("Drives:")
            for i, d in enumerate(drives, start=1):
                print(f"{i}. {d.name}")

        # User folders
        offset = len(drives)
        print("\nUser Folders:")
        for j, folder in enumerate(user_folders, start=1):
            print(f"{offset + j}. {folder.name}")

        print("\n" + "-" * 30)
        print("C. Custom Path")
        print("Q. Quit\n")

        choice = input("Select option: ").strip().lower()
        if choice == "q":
            break
        elif choice == "c":
            path = Path(input("Enter custom path: ").strip()).expanduser()
            if path.exists():
                explorer(path)
            else:
                print(f"Path does not exist: {path}")
        else:
            try:
                idx = int(choice)
                if 1 <= idx <= len(drives):
                    explorer(drives[idx - 1])
                elif len(drives) < idx <= offset + len(user_folders):
                    folder = user_folders[idx - offset - 1]
                    explorer(folder)
                else:
                    print("Invalid choice.")
            except ValueError:
                print("Invalid input.")


if __name__ == "__main__":
    main_menu()