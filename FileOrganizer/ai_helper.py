# ai_helper.py
from transformers import AutoModelForCausalLM, AutoTokenizer
import torch
import os

MODEL_NAME = "TinyLlama/TinyLlama-1.1B-Chat-v1.0"

print("[AI] Loading TinyLlama model (~2GB)... first time may take a while...")
tokenizer = AutoTokenizer.from_pretrained(MODEL_NAME)
model = AutoModelForCausalLM.from_pretrained(
    MODEL_NAME,
    torch_dtype=torch.float16 if torch.cuda.is_available() else torch.float32,
    device_map="auto"
)

CATEGORIES = [
    "Documents", "Images", "Videos", "Music",
    "Certificates", "Archives", "Code", "Other"
]

# Extension-based mapping (fast + reliable)
EXTENSION_MAP = {
    # Images
    ".jpg": "Images", ".jpeg": "Images", ".png": "Images",
    ".gif": "Images", ".bmp": "Images", ".webp": "Images",
    ".tiff": "Images",

    # Documents
    ".pdf": "Documents", ".doc": "Documents", ".docx": "Documents",
    ".txt": "Documents", ".rtf": "Documents", ".odt": "Documents",
    ".xls": "Documents", ".xlsx": "Documents", ".csv": "Documents",
    ".ppt": "Documents", ".pptx": "Documents",

    # Certificates
    ".pem": "Certificates", ".crt": "Certificates", ".cer": "Certificates",
    ".key": "Certificates",

    # Archives
    ".zip": "Archives", ".rar": "Archives", ".tar": "Archives",
    ".gz": "Archives", ".7z": "Archives",

    # Code
    ".py": "Code", ".js": "Code", ".ts": "Code", ".html": "Code",
    ".css": "Code", ".java": "Code", ".c": "Code", ".cpp": "Code",
    ".h": "Code", ".cs": "Code", ".sh": "Code", ".json": "Code",
    ".xml": "Code", ".yaml": "Code", ".yml": "Code",

    # Music
    ".mp3": "Music", ".wav": "Music", ".flac": "Music",
    ".aac": "Music", ".ogg": "Music",

    # Videos
    ".mp4": "Videos", ".mkv": "Videos", ".mov": "Videos",
    ".avi": "Videos", ".wmv": "Videos", ".flv": "Videos"
}

def rule_based_category(file_name: str) -> str:
    ext = os.path.splitext(file_name.lower())[1]
    return EXTENSION_MAP.get(ext, None)

def ai_categorize(file_name: str) -> str:
    """
    Hybrid categorizer:
    - First check by extension
    - If no match, ask AI
    """
    # Rule-based first
    category = rule_based_category(file_name)
    if category:
        return category

    # Fallback: AI model
    prompt = f"""
    You are a file organization assistant.
    Categorize the file "{file_name}" into ONE of these categories:
    {", ".join(CATEGORIES)}.
    If unsure, return "Other".
    Answer with the category name only.
    """

    inputs = tokenizer(prompt, return_tensors="pt").to(model.device)
    with torch.no_grad():
        outputs = model.generate(
            **inputs,
            max_new_tokens=20,
            do_sample=False
        )

    suggestion = tokenizer.decode(outputs[0], skip_special_tokens=True)
    suggestion = suggestion.strip().split("\n")[-1]

    return suggestion if suggestion in CATEGORIES else "Other"