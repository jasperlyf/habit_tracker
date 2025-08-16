# fileorganizer/categories.py

CATEGORIES = {
    "Certificates": {
        "School": [".pdf", ".jpg"],       
        "Work": [".pdf", ".jpg", ".doc"], 
        "Coding": [".crt", ".cer", ".pem", ".pfx", ".p7b", ".p12"], 
    },
    "Documents": {
        "Receipts": [".pdf", ".jpg", ".png"],
        "Medical": [".pdf", ".jpg", ".png"],
        "Reports": [".doc", ".docx", ".pdf"],
    },
    "Installers": {
        "Windows": [".exe", ".msi"],
        "Mac": [".pkg", ".dmg"],
        "Linux": [".deb", ".rpm"],
    },
    "Images": {
        "Photos": [".jpg", ".jpeg", ".png"],
        "Screenshots": [".bmp", ".gif"],
    },
    "Code": {
        "Python": [".py"],
        "C++": [".cpp", ".h", ".hpp"],
        "C": [".c", ".h"],
        "JavaScript": [".js"],
        "Shell": [".sh", ".bat"],
    },
    "Archives": {
        "Compressed": [".zip", ".rar", ".7z"],
        "Tarballs": [".tar", ".gz"],
    },
    "Other": {}
}