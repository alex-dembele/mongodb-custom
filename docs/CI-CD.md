# 🚀 CI/CD Pipeline Documentation

## 📖 Vue d'ensemble

Ce projet utilise GitHub Actions pour automatiser le build, les tests et le déploiement de l'image Docker MongoDB custom.

## 🔄 Workflows Disponibles

### 1. **Build and Push** (`build-and-push.yml`)

**Triggers:**
- Push sur `main` ou `develop`
- Création de tags `v*.*.*`
- Pull Requests vers `main`
- Déclenchement manuel

**Étapes:**
1. ✅ Checkout du code
2. 📝 Lecture de la version depuis `VERSION`
3. 🏷️ Génération des métadonnées Docker
4. 🔧 Configuration de QEMU et Buildx
5. 🔐 Login au registry Docker
6. 🏗️ Build multi-architecture (amd64 + arm64)
7. 📤 Push vers Docker Hub
8. 🔍 Scan de sécurité avec Trivy
9. 🎉 Création de release GitHub (si tag)

**Variables d'environnement:**
```bash
REGISTRY=docker.io
IMAGE_NAME=${{ secrets.DOCKER_USERNAME }}/mongodb-custom
MONGODB_VERSION=7.0
PLATFORMS=linux/amd64,linux/arm64
```

### 2. **PR Checks** (`pr-check.yml`)

**Triggers:**
- Pull Requests vers `main` ou `develop`

**Validations:**
- ✅ Format du fichier VERSION
- ✅ Existence et syntaxe du Dockerfile
- ✅ Lint du Dockerfile (Hadolint)
- ✅ Validation du script d'init MongoDB
- ✅ Validation du script de build
- ✅ Validation des manifests Kubernetes
- ✅ Détection de secrets dans le code
- ✅ Test de build Docker (amd64 uniquement)

### 3. **Security Scan** (`security-scan.yml`)

**Triggers:**
- Quotidien à 2h00 UTC
- Déclenchement manuel

**Actions:**
- 🔍 Scan des vulnérabilités avec Trivy
- 📤 Upload des résultats vers GitHub Security
- 📧 Notification en cas de vulnérabilités critiques

## 🔐 Secrets GitHub Requis

Configurer dans `Settings > Secrets and variables > Actions`:

| Secret | Description | Exemple |
|--------|-------------|---------|
| `DOCKER_USERNAME` | Username Docker Hub | `mycompany` |
| `DOCKER_PASSWORD` | Password/Token Docker Hub | `dckr_pat_xxx...` |

### Comment créer un token Docker Hub
```bash
# 1. Se connecter sur https://hub.docker.com
# 2. Account Settings > Security > New Access Token
# 3. Nom: "github-actions"
# 4. Permissions: Read, Write, Delete
# 5. Copier le token et l'ajouter dans GitHub Secrets
```

## 📦 Stratégie de Tags

L'image est taguée automatiquement selon le contexte :

| Contexte | Tags générés | Exemple |
|----------|--------------|---------|
| Push sur `main` | `latest`, `<version>`, `<sha>` | `latest`, `1.0.0`, `main-a1b2c3d` |
| Push sur `develop` | `develop`, `develop-<sha>` | `develop`, `develop-a1b2c3d` |
| Tag Git `v1.2.3` | `1.2.3`, `1.2`, `latest` | `1.2.3`, `1.2`, `latest` |
| Pull Request #42 | `pr-42` | `pr-42` |

## 🚀 Déploiement

### Déploiement automatique (via tag)
```bash
# 1. Mettre à jour VERSION
echo "1.2.3" > VERSION
git add VERSION
git commit -m "chore: bump version to 1.2.3"

# 2. Créer un tag
git tag -a v1.2.3 -m "Release v1.2.3"

# 3. Pousser le tag
git push origin v1.2.3

# ✨ Le pipeline va automatiquement :
# - Builder l'image multi-arch
# - Scanner les vulnérabilités
# - Pousser vers Docker Hub
# - Créer une GitHub Release
```

### Déploiement manuel
```bash
# Via l'interface GitHub :
# Actions > Build and Push > Run workflow
# ✅ Cocher "Push image to registry"
```

### Build local (sans push)
```bash
# Utiliser le script
./scripts/build-multiarch.sh

# Ou avec Docker directement
cd docker/
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  --tag mycompany/mongodb-custom:local \
  .
```

## 📊 Monitoring du Pipeline

### Voir les runs
```bash
# Via l'interface web
https://github.com/<user>/<repo>/actions

# Ou avec GitHub CLI
gh run list
gh run view <run-id>
gh run watch
```

### Logs en temps réel
```bash
# Suivre un run en cours
gh run watch

# Voir les logs d'un job spécifique
gh run view <run-id> --log
```

## 🔍 Sécurité

### Scan des vulnérabilités

Le pipeline utilise **Trivy** pour scanner les vulnérabilités :

- ✅ Scan automatique après chaque build
- ✅ Scan quotidien programmé (2h00 UTC)
- ✅ Résultats visibles dans l'onglet "Security"
- ✅ Severity levels : CRITICAL, HIGH, MEDIUM, LOW

### Consulter les résultats
```bash
# Via l'interface web
https://github.com/<user>/<repo>/security/code-scanning

# Ou avec GitHub CLI
gh api /repos/<user>/<repo>/code-scanning/alerts
```

## 🐛 Troubleshooting

### Build échoue : "buildx not found"
```yaml
# S'assurer que setup-buildx-action est bien présent
- name: Set up Docker Buildx
  uses: docker/setup-buildx-action@v3
```

### Push échoue : "authentication required"
```bash
# Vérifier que les secrets sont bien configurés
# Settings > Secrets > DOCKER_USERNAME et DOCKER_PASSWORD

# Tester le login manuellement
echo $DOCKER_PASSWORD | docker login -u $DOCKER_USERNAME --password-stdin
```

### Build multi-arch lent
```yaml
# Utiliser le cache GitHub Actions
cache-from: type=gha
cache-to: type=gha,mode=max
```

### Tag Git ne déclenche pas le pipeline
```bash
# S'assurer que le tag commence par 'v'
git tag v1.0.0  # ✅ Correct
git tag 1.0.0   # ❌ Ne déclenche pas

# Vérifier le pattern dans le workflow
on:
  push:
    tags:
      - 'v*.*.*'  # Doit commencer par 'v'
```

## 📈 Optimisations

### Cache Build

Le pipeline utilise le cache GitHub Actions pour accélérer les builds :
```yaml
cache-from: type=gha
cache-to: type=gha,mode=max
```

**Résultats :**
- Premier build : ~10-15 minutes
- Builds suivants : ~3-5 minutes

### Build Parallèle

Les architectures sont buildées en parallèle grâce à buildx :
```yaml
platforms: linux/amd64,linux/arm64
```

## 🔗 Intégrations

### Badge de statut

Ajouter dans le README.md :
```markdown
![Build Status](https://github.com/<user>/<repo>/workflows/Build%20and%20Push%20Docker%20Image/badge.svg)
```

### Notifications

Configurer les notifications :
- Repository > Settings > Notifications
- Activer "Actions" pour recevoir les alertes

## 📚 Ressources

- [GitHub Actions Documentation](https://docs.github.com/en/actions)
- [Docker Buildx](https://docs.docker.com/buildx/working-with-buildx/)
- [Trivy Security Scanner](https://github.com/aquasecurity/trivy)
- [Hadolint Dockerfile Linter](https://github.com/hadolint/hadolint)