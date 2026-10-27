import re
import os

files = [
    'lib/screens/page_livreur/profil_livreur_screen.dart',
    'lib/screens/page_vendeur/profil_vendeur_screen.dart',
    'lib/screens/page_acheteur/profil_acheteur_screen.dart'
]

def remove_const(match):
    # match.group(1) is the Widget name with parenthesis
    return match.group(1)

for file_path in files:
    if not os.path.exists(file_path):
        continue
        
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()

    # 1. Fix static const Color _cardColor
    content = re.sub(r'static\s+const\s+Color\s+_cardColor\s*=\s*Theme\.of\(context\)\.cardColor;', 'Color get _cardColor => Theme.of(context).cardColor;', content)
    
    # 2. Fix static const _cardColor = Theme.of(context) (just in case)
    content = re.sub(r'static\s+const\s+_cardColor\s*=\s*Theme\.of\(context\)\.cardColor;', 'Color get _cardColor => Theme.of(context).cardColor;', content)

    # 3. Remove `const ` before dynamic widgets and styles.
    widgets = ['Text', 'TextStyle', 'SnackBar', 'InputDecoration', 'Center', 'Padding', 'Expanded', 'Row', 'Column', 'SizedBox', 'Icon', 'BoxDecoration']
    
    for w in widgets:
        pattern = r'const\s+(' + w + r'\()'
        content = re.sub(pattern, remove_const, content)
        
    with open(file_path, 'w', encoding='utf-8') as f:
        f.write(content)

print("Fixed const errors successfully!")
