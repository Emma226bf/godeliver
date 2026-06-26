from PIL import Image
import os

def remove_background_floodfill(input_path, output_path):
    """
    Supprime le fond blanc avec flood fill depuis les coins,
    plus efficace pour les logos avec anti-aliasing.
    """
    img = Image.open(input_path).convert("RGBA")
    width, height = img.size
    pixels = img.load()

    # Flood fill depuis les 4 coins pour trouver le fond
    # On utilise un seuil élevé pour les pixels "quasi-blancs"
    def is_background(r, g, b, a, threshold=230):
        return r >= threshold and g >= threshold and b >= threshold

    # Créer un masque des pixels à rendre transparents
    visited = [[False] * height for _ in range(width)]
    queue = []

    # Ajouter les 4 coins comme points de départ
    corners = [(0, 0), (width-1, 0), (0, height-1), (width-1, height-1)]
    for cx, cy in corners:
        r, g, b, a = pixels[cx, cy]
        if is_background(r, g, b, a):
            queue.append((cx, cy))
            visited[cx][cy] = True

    # Flood fill BFS
    while queue:
        x, y = queue.pop(0)
        r, g, b, a = pixels[x, y]
        if is_background(r, g, b, a):
            pixels[x, y] = (r, g, b, 0)  # Rendre transparent
            for dx, dy in [(-1,0),(1,0),(0,-1),(0,1)]:
                nx, ny = x+dx, y+dy
                if 0 <= nx < width and 0 <= ny < height and not visited[nx][ny]:
                    nr, ng, nb, na = pixels[nx, ny]
                    if is_background(nr, ng, nb, na, threshold=200):
                        visited[nx][ny] = True
                        queue.append((nx, ny))

    img.save(output_path, "PNG")
    print(f"Sauvegardé: {output_path}")

# Traiter le nouveau logo (prod)
input_file = "assets/new_logo_prod.png"
if not os.path.exists(input_file):
    input_file = "assets/new_logo.png"

print(f"Traitement de: {input_file}")

# Sauvegarder le logo traité dans tous les fichiers logo
remove_background_floodfill(input_file, "assets/logo_transparent.png")
remove_background_floodfill(input_file, "assets/logo_scooter.png")
remove_background_floodfill(input_file, "assets/logo.png")

print("Tous les logos ont été mis à jour avec succès!")
