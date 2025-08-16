# FileOrganizer

A Python tool to automatically organize messy folders (like **Downloads**) into clean categories such as **Documents, Images, Certificates, Archives, Code, Music, Videos**, and more.  
It supports previewing changes before execution and undoing the last operation.

---

## ✨ Features

- 📂 Automatically categorizes files by extension (e.g., `.pdf → Documents/Reports`, `.zip → Archives/Compressed`, `.png → Images/Screenshots`)
- 🧠 AI-based fallback categorization (for files without extensions or unknown types)
- 🖥 Detects common user folders (Downloads, Documents, Desktop, etc.)
- 🌳 Tree view preview before committing changes
- ⏪ Undo last operation with one command
- 🔍 Alphabetically sorted preview for better readability

---

## 🛠 Tech Stack

- **Language:** Python 3.9+
- **Core Modules:**
  - `pathlib` — modern filesystem handling
  - `json` — logging & undo functionality
  - `os` — system environment access
- **Optional AI Integration:**
  - Hugging Face models (e.g., **TinyLlama**, **Mistral**)
  - `.env` support via `python-dotenv`
- **CLI:** Pure Python (no extra dependencies for core features)

---

## 📦 Installation

Clone the repository and install dependencies:

```bash
git clone https://github.com/yourusername/FileOrganizer.git
cd FileOrganizer
pip install -r requirements.txt
```
