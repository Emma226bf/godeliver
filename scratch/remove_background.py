from PIL import Image

img = Image.open('c:/Users/Jonathan/Desktop/Mes dossiers/godeliver/assets/logo.png')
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
img.save('c:/Users/Jonathan/Desktop/Mes dossiers/godeliver/assets/logo.png', "PNG")
print("Fond blanc rendu transparent avec Pillow !")
