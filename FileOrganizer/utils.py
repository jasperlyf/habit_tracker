import json
from pathlib import Path
from ai_helper import ai_categorize

LOG_FILENAME = ".organizer_log.json"

# === Extension → Category/Subcategory rules ===
EXTENSION_MAP = {
    "Documents": {
        "Reports": [".doc", ".docx", ".odt", ".rtf", ".txt", ".pdf"],
        "Spreadsheets": [".xls", ".xlsx", ".ods", ".csv"],
        "Presentations": [".ppt", ".pptx", ".odp"]
    },
    "Images": {
        "Screenshots": [".png", ".jpg", ".jpeg", ".gif", ".bmp", ".tiff", ".webp"],
    },
    "Videos": {
        "Movies": [".mp4", ".avi", ".mov", ".mkv", ".flv", ".wmv"],
    },
    "Music": {
        "Audio": [".mp3", ".wav", ".flac", ".aac", ".ogg", ".wma"],
    },
    "Certificates": {
        "School": [".crt", ".pem", ".cer"],
    },
    "Archives": {
        "Compressed": [".zip", ".rar", ".7z", ".tar", ".gz", ".bz2"],
    },
    "Code": {
        "Source": [".c", ".cpp", ".h", ".hpp", ".py", ".js", ".ts", ".java", ".cs", ".php", ".rb", ".go", ".rs", ".swift", ".kt", ".m", ".sh", ".bat"],
    }
}

# === Category resolution ===
def get_category(file_path: Path):
    ext = file_path.suffix.lower()
    if not ext:
        # no extension → fallback to AI
        return ai_categorize(file_path.name), None

    for category, subcats in EXTENSION_MAP.items():
        for subcat, extensions in subcats.items():
            if ext in extensions:
                return category, subcat

    # if no extension match → fallback to AI
    return ai_categorize(file_path.name), None


# === Logging for undo ===
def record_log(moves, root_path: Path):
    log_path = Path(root_path) / LOG_FILENAME
    log_data = [{"src": str(src), "dst": str(dst)} for src, dst in moves]

    with open(log_path, "w", encoding="utf-8") as f:
        json.dump(log_data, f, indent=2)


def undo_last_organize(root_path: Path):
    log_path = Path(root_path) / LOG_FILENAME
    if not log_path.exists():
        print("No log found to undo.")
        return

    with open(log_path, "r", encoding="utf-8") as f:
        moves = json.load(f)

    for move in reversed(moves):
        dst = Path(move["dst"])
        src = Path(move["src"])
        if dst.exists():
            dst.replace(src)

    log_path.unlink()
    print("Undo completed.")


# === Group moves for tree preview ===
def group_moves(moves, root_path: Path):
    grouped = {}
    for src, dst in moves:
        rel = dst.relative_to(root_path)
        parts = rel.parts
        d = grouped
        for part in parts[:-1]:
            d = d.setdefault(part, {})
        d.setdefault("__files__", []).append(parts[-1])
    return grouped


# === Pretty print tree ===
def print_tree(grouped, root, indent="", is_root=True, is_last=True):
    if is_root:
        print("\nPreview of how files will be organized")
        print(f"Target Path: {root}\n")

    items = sorted(grouped.items(), key=lambda x: x[0].lower())
    count = len(items)

    for idx, (key, value) in enumerate(items):
        connector = "└── " if idx == count - 1 else "├── "

        if key == "__files__":
            files = sorted(value, key=lambda s: s.lower())
            for f_idx, f in enumerate(files):
                f_connector = "└── " if f_idx == len(files) - 1 else "├── "
                print(f"{indent}{f_connector}{f}")
        else:
            print(f"{indent}{connector}{key}")
            new_indent = indent + ("    " if idx == count - 1 else "│   ")
            print_tree(value, root, new_indent, is_root=False, is_last=(idx == count - 1))