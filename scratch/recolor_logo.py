from PIL import Image

def recolor_image(path, backup_path):
    # Save a backup
    img = Image.open(path)
    img.save(backup_path)
    
    img = img.convert("RGBA")
    datas = img.getdata()
    
    # Target dark blue: (6, 73, 222) / (5, 72, 221) / (7, 74, 223) etc.
    # New light blue: (33, 150, 243, 255) -> 0xFF2196F3
    
    new_data = []
    for item in datas:
        r, g, b, a = item
        # If the pixel is dark blue (r is low, g is medium, b is high)
        if r < 30 and 50 < g < 100 and 190 < b < 250:
            # Replace with Color(0xFF2196F3) = (33, 150, 243, a)
            new_data.append((33, 150, 243, a))
        else:
            new_data.append(item)
            
    img.putdata(new_data)
    img.save(path)
    print(f"Recolored {path} successfully!")

if __name__ == '__main__':
    recolor_image('assets/logo_transparent.png', 'assets/logo_transparent_backup.png')
    recolor_image('assets/logo.png', 'assets/logo_backup.png')
