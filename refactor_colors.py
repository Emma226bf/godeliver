import re
import os

files = [
    'lib/screens/page_livreur/profil_livreur_screen.dart',
    'lib/screens/page_vendeur/profil_vendeur_screen.dart',
    'lib/screens/page_acheteur/profil_acheteur_screen.dart'
]

for file_path in files:
    if not os.path.exists(file_path):
        continue
        
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()
        
    # Replace Scaffold background
    content = re.sub(r'backgroundColor:\s*Colors\.white,', 'backgroundColor: Theme.of(context).scaffoldBackgroundColor,', content)
    content = re.sub(r'backgroundColor:\s*_backgroundColor,', 'backgroundColor: Theme.of(context).scaffoldBackgroundColor,', content)
    
    # Replace block container backgrounds conventionally used in the profile body
    content = re.sub(r'color:\s*const\s*Color\(0xFFF5F7FA\)', 'color: Theme.of(context).cardColor', content)
    content = re.sub(r'color:\s*Colors\.white,\s*borderRadius', 'color: Theme.of(context).cardColor, borderRadius', content)
    
    # Replace major text colors
    content = re.sub(r'color:\s*Color\(0xFF1A1A2E\)', 'color: Theme.of(context).textTheme.bodyLarge?.color ?? const Color(0xFF1A1A2E)', content)
    content = re.sub(r'color:\s*const\s*Color\(0xFF1A1A2E\)', 'color: Theme.of(context).textTheme.bodyLarge?.color ?? const Color(0xFF1A1A2E)', content)
    content = re.sub(r'color:\s*_textDark', 'color: Theme.of(context).textTheme.bodyLarge?.color ?? const Color(0xFF1A1A2E)', content)
    
    # Other items
    content = re.sub(r'color:\s*const\s*Color\(0xFF555555\)', 'color: Theme.of(context).iconTheme.color ?? const Color(0xFF555555)', content)
    
    # For vendor/acheteur background _cardColor definition
    content = re.sub(r'Color\s+_cardColor\s*=\s*Colors.white', 'Color _cardColor = Theme.of(context).cardColor', content)

    # Note: text styles without color use default color which is proper.
    
    with open(file_path, 'w', encoding='utf-8') as f:
        f.write(content)
        
print("Refactored colors successfully!")
