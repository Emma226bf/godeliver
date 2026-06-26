from PIL import Image
import os

input_path = 'assets/new_logo.png'
if not os.path.exists(input_path):
    print(f"File not found: {input_path}")
    exit(1)

img = Image.open(input_path)
img = img.convert("RGBA")
datas = img.getdata()

newData = []
for item in datas:
    # Si le pixel est très blanc (R > 240, G > 240, B > 240)
    if item[0] > 240 and item[1] > 240 and item[2] > 240:
        # Rendre transparent
        newData.append((255, 255, 255, 0))
    else:
        newData.append(item)

img.putdata(newData)

# Overwrite existing logos
img.save('assets/logo.png', "PNG")
img.save('assets/logo_transparent.png', "PNG")
img.save('assets/logo_scooter.png', "PNG")

print("Fond blanc rendu transparent avec Pillow ! Nouveaux logos sauvegardés.")
