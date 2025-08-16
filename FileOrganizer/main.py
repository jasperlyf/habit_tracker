import os
import platform
import shutil
import json
from pathlib import Path
from collections import defaultdict

# Colors
CYAN = "\033[96m"
WHITE = "\033[97m"
BOLD = "\033[1m"
RESET = "\033[0m"

LOG_FILENAME = ".organizer_log.json"

# Main classification rules
MAIN_CATEGORIES = {
    "Certificates": {
        "Coding Certificates": ["certificate", "cert", "programming", "developer", "coding"],
        "School Certificates": ["degree", "diploma", "school", "university", "transcript"],
        "Other Certificates": []
    },
    "Installation Files": {
        "OS Installers": [".iso", ".dmg", ".pkg"],
        "Software Installers": ["setup", "installer", "install", ".exe", ".msi"]
    },
    "Receipts & Bills": {
        "Travel Receipts": ["flight", "airbnb", "hotel", "booking", "ticket"],
        "Shopping Receipts": ["receipt", "invoice", "order"],
        "Utility Bills": ["electricity", "water", "gas", "internet", "bill"]
    },
    "Medical Documents": {
        "Medical Certificates": ["medical", "mc", "clinic", "doctor", "hospital"],
        "Medical Reports": ["report", "scan", "xray", "diagnosis"]
    },
    "Images & Media": {
        "Photos": [".jpg", ".jpeg", ".png"],
        "Screenshots": ["screenshot", "capture"],
        "Design Assets": ["logo", "design", "ui", "banner"]
    },
    "Development Files": {
        "Python": [".py"],
        "C++": [".cpp", ".h"],
        "JavaScript": [".js", ".ts"],
        "Java": [".java"],
        "HTML/CSS": [".html", ".css"]
    },
    "Documents": {
        "Word Docs": [".doc", ".docx"],
        "PDFs": [".pdf"],
        "Spreadsheets": [".xls", ".xlsx", ".csv"]
    },
    "Others": {
        "Unknown": []
    }
}

def list_drives():
    drives = []
    system = platform.system()
    if system == "Windows":
        import string
        from ctypes import windll
        bitmask = windll.kernel32.GetLogicalDrives()
        for letter in string.ascii_uppercase:
            if bitmask & 1:
                drives.append(f"{letter}:/")
            bitmask >>= 1
    elif system == "Darwin":
        volumes = Path("/Volumes")
        drives = [str(p) for p in volumes.iterdir() if p.is_dir()]
    return drives

def list_user_folders():
    home = Path.home()
    return [p for p in home.iterdir() if p.is_dir() and not p.name.startswith('.')]

def categorize_file(file_path):
    name_lower = file_path.stem.lower()
    ext_lower = file_path.suffix.lower()

    for main_cat, subcats in MAIN_CATEGORIES.items():
        for subcat, patterns in subcats.items():
            for pat in patterns:
                if pat.startswith(".") and ext_lower == pat:
                    return main_cat, subcat
                elif pat in name_lower:
                    return main_cat, subcat
    return "Others", "Unknown"

def get_target_path(file_path, drive_root):
    main_cat, sub_cat = categorize_file(file_path)
    return Path(drive_root) / main_cat / sub_cat / file_path.name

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
    for _, dst in moves:
        parts = dst.relative_to(dst.anchor).parts
        root_key = f"{dst.anchor}{parts[0]}"
        node = tree[root_key]
        for part in parts[1:-1]:
            node = node.setdefault(part, {})
        node.setdefault("files", []).append(dst.name)
    return tree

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

if __name__ == "__main__":
    menu_items = []
    drives = list_drives()
    user_folders = list_user_folders()

    print("\nSelect a source to organize:\n")

    print("Available Drives:")
    for d in drives:
        menu_items.append(d)
        print(f"{len(menu_items)}. {d}")

    print("\nUser Folders:")
    for folder in user_folders:
        menu_items.append(str(folder))
        print(f"{len(menu_items)}. {folder.name} ({folder})")

    custom_index = len(menu_items) + 1
    print(f"\n{custom_index}. Custom Path")

    choice = input("\nSelect a number: ").strip()
    if not choice.isdigit() or not (1 <= int(choice) <= custom_index):
        print("Invalid choice.")
        exit()

    choice = int(choice)
    if choice == custom_index:
        custom_path = input("Enter the full path: ").strip()
        if not Path(custom_path).exists():
            print("Path not found.")
            exit()
        source_path = custom_path
    else:
        source_path = menu_items[choice - 1]

    print("\n1. Organize (Hybrid - Default)")
    print("2. Undo Last Organize")
    sub_choice = input("Select option [1]: ").strip()
    if sub_choice in ["", "1"]:
        organize_drive_root(source_path)
    elif sub_choice == "2":
        undo_last_organize(source_path)
    else:
        print("Invalid option.")