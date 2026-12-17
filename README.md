# automator
Images Docker d'Axway Automator Core Services 4.1.9 P1 et Frontend 1.7.6, avec leur documentation de mise en place (PDF et Word).

## Contenu

- `images/` : une archive `.tar.gz` par image (`docker save | gzip`), stockée avec Git LFS ; `images.txt` associe chaque fichier à son image, `SHA256SUMS` donne leurs empreintes.
- `load_images_podman.sh` / `load_images_podman.ps1` : chargement dans Podman (Linux / Windows).
- `Mise_en_place_Frontend_1.7.6_CoreServices_4.1.9_P1.pdf` / `.docx` : installation et variables.

## Récupérer les images

```bash
git lfs install
git clone https://github.com/brahimS78/automator.git
cd automator
```

Pour ne télécharger que certaines images (par exemple le Frontend seul) :

```bash
GIT_LFS_SKIP_SMUDGE=1 git clone https://github.com/brahimS78/automator.git
cd automator
git lfs pull --include="images/automator-frontend-1.7.6.tar.gz"
```

## Charger les images dans Podman

```bash
bash load_images_podman.sh                                   # toutes les images
bash load_images_podman.sh automator-frontend-1.7.6.tar.gz   # une seule
.\load_images_podman.ps1                                     # Windows / Podman Desktop
```

Chaque fichier est vérifié (SHA-256), chargé, puis contrôlé avec `podman image exists`. Avec `install_cs.sh` sans Docker, les conteneurs tournent en root : charger alors les images avec `sudo`.

Sans script : `podman load -i images/<fichier>.tar.gz` (ou `docker load -i`).
