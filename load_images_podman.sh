#!/usr/bin/env bash
# Charge dans Podman les images Automator Core Services 4.1.9 P1 + Frontend 1.7.6,
# fournies une par fichier dans images/ (docker save | gzip).
#
# Usage : ./load_images_podman.sh [image1.tar.gz ...]
#   - sans argument : toutes les images listées dans images/images.txt
#   - avec arguments : seulement les fichiers donnés (ex. automator-frontend-1.7.6.tar.gz)
#   - à lancer avec l'utilisateur qui fera tourner les conteneurs
#     (Podman rootless : les images sont propres à chaque utilisateur ;
#      lancer avec sudo si les conteneurs tournent en root, comme install_cs.sh).
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)/images"
LIST="$DIR/images.txt"

command -v podman >/dev/null || { echo "Erreur : podman n'est pas installé" >&2; exit 1; }
[ -f "$LIST" ] || { echo "Erreur : liste introuvable : $LIST" >&2; exit 1; }
cd "$DIR"

if [ "$#" -gt 0 ]; then FILES=("$@"); else mapfile -t FILES < <(awk 'NF {print $1}' images.txt); fi

missing=0
for f in "${FILES[@]}"; do
  f="$(basename "$f")"
  img="$(awk -v f="$f" '$1 == f {print $2}' images.txt)"
  [ -n "$img" ] || { echo "Erreur : $f absent de images.txt" >&2; exit 1; }
  [ -f "$f" ] || { echo "Erreur : fichier introuvable : $DIR/$f" >&2; exit 1; }
  if head -c 40 "$f" | grep -q "git-lfs"; then
    echo "Erreur : $f n'est qu'un pointeur Git LFS. Lancer : git lfs pull" >&2; exit 1
  fi

  echo ">>> $f"
  # 1. Contrôle d'intégrité
  grep " \*\?$f\$" SHA256SUMS | sed 's/ \*/  /' | sha256sum -c --quiet - && echo "  SHA-256 OK"
  # 2. Chargement
  podman load -q -i "$f"
  # 3. Vérification
  if podman image exists "$img"; then echo "  OK       $img"; else echo "  MANQUANT $img"; missing=$((missing+1)); fi
done

[ "$missing" -eq 0 ] || { echo "Erreur : $missing image(s) manquante(s)" >&2; exit 1; }
echo ">>> Terminé : ${#FILES[@]} image(s) chargée(s). Les docker-compose Axway se lancent avec 'podman compose'."
