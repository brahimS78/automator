#!/usr/bin/env bash
# Charge dans Podman les images Automator Core Services 4.1.9 P1 + Frontend 1.7.6
# depuis l'archive produite par save_images.sh (docker save | gzip).
#
# Usage : ./load_images_podman.sh [archive.tar.gz]
#   - à lancer avec l'utilisateur qui fera tourner les conteneurs
#     (Podman rootless : les images sont propres à chaque utilisateur ;
#      lancer avec sudo si les conteneurs tournent en root).
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
ARCHIVE="${1:-$DIR/automator_CS-4.1.9_P1_frontend-1.7.6_images.tar.gz}"
LIST="$DIR/images.txt"

command -v podman >/dev/null || { echo "Erreur : podman n'est pas installé" >&2; exit 1; }
[ -f "$ARCHIVE" ] || { echo "Erreur : archive introuvable : $ARCHIVE" >&2; exit 1; }

# 1. Contrôle d'intégrité (si le fichier .sha256 est présent)
if [ -f "$ARCHIVE.sha256" ]; then
  echo ">>> Vérification SHA-256"
  ( cd "$(dirname "$ARCHIVE")" && sha256sum -c "$(basename "$ARCHIVE").sha256" )
fi

# 2. Chargement (podman lit directement le .tar.gz, plusieurs images par archive)
echo ">>> podman load -i $ARCHIVE"
podman load -i "$ARCHIVE"

# 3. Vérification : chaque image attendue doit être présente
if [ -f "$LIST" ]; then
  echo ">>> Contrôle des images chargées"
  missing=0
  while IFS= read -r img; do
    [ -z "$img" ] && continue
    if podman image exists "$img"; then
      echo "  OK       $img"
    else
      echo "  MANQUANT $img"; missing=$((missing+1))
    fi
  done < "$LIST"
  [ "$missing" -eq 0 ] || { echo "Erreur : $missing image(s) manquante(s)" >&2; exit 1; }
fi

echo ">>> Terminé. Les fichiers docker-compose Axway se lancent avec 'podman compose' (ou podman-compose)."
