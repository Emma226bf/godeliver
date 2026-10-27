import re
import os

files = [
    'lib/screens/page_livreur/profil_livreur_screen.dart',
    'lib/screens/page_vendeur/profil_vendeur_screen.dart',
    'lib/screens/page_acheteur/profil_acheteur_screen.dart'
]

def add_tr(match):
    text_content = match.group(1)
    if '.tr' in match.group(0) or '$' in text_content or '{' in text_content:
        return match.group(0)
    return f"Text('{text_content}'.tr"

def add_tr_label(match):
    prefix = match.group(1)
    text_content = match.group(2)
    if '.tr' in match.group(0) or '$' in text_content or '{' in text_content:
        return match.group(0)
    return f"{prefix}'{text_content}'.tr"

for file_path in files:
    if not os.path.exists(file_path):
        continue
        
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()
        
    # Translate Text('...')
    content = re.sub(r"Text\(\s*'([^']+)'", add_tr, content)
    
    # Translate label: '...' and title: '...'
    content = re.sub(r"(label:\s*)'([^']+)'", add_tr_label, content)
    content = re.sub(r"(title:\s*)'([^']+)'", add_tr_label, content)
    content = re.sub(r"(hintText:\s*)'([^']+)'", add_tr_label, content)
    
    with open(file_path, 'w', encoding='utf-8') as f:
        f.write(content)

print("Translated UI strings successfully!")
