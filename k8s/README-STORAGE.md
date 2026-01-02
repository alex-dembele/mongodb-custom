# 💾 Gestion du Stockage MongoDB sur Kubernetes

## 📖 Vue d'ensemble

Ce document décrit la configuration du stockage persistant pour MongoDB sur Kubernetes.

## 📦 Volumes Persistants Créés

### 1. **mongodb-data-pvc** (Principal)
- **Taille** : 10Gi
- **Usage** : Données MongoDB (/data/db)
- **Critique** : ⚠️ OUI - Contient toutes les données

### 2. **mongodb-backup-pvc** (Optionnel)
- **Taille** : 20Gi  
- **Usage** : Backups MongoDB
- **Critique** : ⚠️ Recommandé en production

### 3. **mongodb-logs-pvc** (Optionnel)
- **Taille** : 5Gi
- **Usage** : Logs et audits
- **Critique** : ℹ️ Optionnel

## 🎯 StorageClass par Environnement

### Développement / Test
```yaml
storageClassName: standard        # ou local-path pour k3s/minikube
resources:
  requests:
    storage: 5Gi                  # Petite taille suffisante
```

### Staging
```yaml
storageClassName: gp2             # AWS EBS
resources:
  requests:
    storage: 10Gi
```

### Production
```yaml
storageClassName: fast-ssd        # SSD haute performance
resources:
  requests:
    storage: 50Gi                 # Dimensionnement selon besoins
```

## 🔧 Configuration par Provider Cloud

### Amazon EKS (AWS)
```yaml
storageClassName: gp3             # EBS gp3 (recommandé)
# ou gp2 pour compatibilité
# ou io1/io2 pour haute performance IOPS
```

### Google GKE
```yaml
storageClassName: pd-ssd          # Persistent Disk SSD
# ou pd-standard pour HDD
# ou pd-balanced pour compromis prix/performance
```

### Azure AKS
```yaml
storageClassName: managed-premium # Premium SSD
# ou managed pour Standard HDD
```

### Bare Metal / On-Premise
```yaml
storageClassName: local-path      # Stockage local
# ou créer une StorageClass personnalisée avec Ceph, NFS, etc.
```

## 📊 Dimensionnement du Stockage

### Calcul de la taille nécessaire
```bash
# Formule approximative :
# Storage = (DataSize × 1.5) + IndexSize + OplogSize + SafetyMargin

# Exemple :
# - Données : 20GB
# - Indexes : 5GB  
# - Oplog : 5GB (replica sets)
# - Marge : 20%
# Total : (20 × 1.5) + 5 + 5 = 40GB + 20% = 48GB → Provisioner 50GB
```

### Recommandations par usage

| Type d'usage | Taille Data | Taille Backup | Taille Logs |
|--------------|-------------|---------------|-------------|
| Dev/Test | 5-10Gi | 10Gi | 2Gi |
| Petite App | 10-20Gi | 20-40Gi | 5Gi |
| Application Moyenne | 50-100Gi | 100-200Gi | 10Gi |
| Grande App | 200Gi+ | 400Gi+ | 20Gi+ |

## 🚀 Déploiement

### 1. Vérifier les StorageClass disponibles
```bash
kubectl get storageclass

# Voir les détails
kubectl describe storageclass standard
```

### 2. Adapter la StorageClass si nécessaire
```bash
# Éditer le fichier pvc.yaml
vim k8s/pvc.yaml

# Changer "standard" par votre StorageClass
```

### 3. Créer les PVC
```bash
# Créer seulement le PVC principal
kubectl apply -f k8s/pvc.yaml

# Ou créer tous les PVC
kubectl apply -f k8s/pvc.yaml
```

### 4. Vérifier le statut
```bash
# Voir tous les PVC
kubectl get pvc -n mongodb

# Détails d'un PVC
kubectl describe pvc mongodb-data-pvc -n mongodb

# Attendre que le statut soit "Bound"
kubectl wait --for=condition=Bound pvc/mongodb-data-pvc -n mongodb --timeout=120s
```

## 🔍 Monitoring et Maintenance

### Vérifier l'utilisation du stockage
```bash
# Se connecter au pod MongoDB
kubectl exec -it -n mongodb <pod-name> -- bash

# Voir l'espace disque utilisé
df -h /data/db

# Voir la taille de la base
du -sh /data/db/*
```

### Expansion du volume (si supporté)
```bash
# Vérifier si la StorageClass supporte l'expansion
kubectl get storageclass standard -o yaml | grep allowVolumeExpansion

# Si "true", éditer le PVC
kubectl edit pvc mongodb-data-pvc -n mongodb

# Changer la taille :
# spec:
#   resources:
#     requests:
#       storage: 20Gi  # Nouvelle taille (doit être > ancienne)

# Le volume sera automatiquement étendu
```

## 💾 Sauvegarde et Restauration

### Backup manuel avec le PVC backup
```bash
# Exec dans le pod
kubectl exec -it -n mongodb mongodb-0 -- bash

# Lancer le backup
mongodump --out=/data/backup/manual-backup-$(date +%Y%m%d)

# Vérifier
ls -lh /data/backup/
```

### Restauration depuis backup
```bash
# Exec dans le pod
kubectl exec -it -n mongodb mongodb-0 -- bash

# Restaurer
mongorestore /data/backup/manual-backup-20260102/

# Ou restaurer une base spécifique
mongorestore --db=appdb /data/backup/manual-backup-20260102/appdb/
```

## 🛡️ Bonnes Pratiques

### ✅ À FAIRE

1. **Utiliser SSD en production** pour de meilleures performances
2. **Activer allowVolumeExpansion** sur la StorageClass
3. **Monitorer l'utilisation** régulièrement
4. **Prévoir 30-40% de marge** sur la taille
5. **Tester les backups** régulièrement
6. **Utiliser des PVC séparés** pour data/backup/logs
7. **Configurer des snapshots** si supporté par le provider

### ❌ À ÉVITER

1. Utiliser `hostPath` en production (pas de persistence)
2. Sous-dimensionner le stockage
3. Oublier les backups
4. Utiliser HDD pour bases volumineuses
5. Partager le même PVC entre plusieurs pods (sans StatefulSet)

## 🔧 Troubleshooting

### PVC reste en "Pending"
```bash
# Vérifier les events
kubectl describe pvc mongodb-data-pvc -n mongodb

# Causes courantes :
# - StorageClass inexistante
# - Quota de stockage atteint
# - Pas de PV disponible
# - Provisioner non configuré
```

### Espace disque plein
```bash
# Vérifier l'utilisation
kubectl exec -n mongodb mongodb-0 -- df -h /data/db

# Solutions :
# 1. Étendre le PVC (si supporté)
# 2. Nettoyer les anciennes données
# 3. Archiver et supprimer les logs
# 4. Compacter la base (compact command)
```

## 📚 Ressources

- [Kubernetes Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)
- [StorageClass Documentation](https://kubernetes.io/docs/concepts/storage/storage-classes/)
- [MongoDB Storage Recommendations](https://docs.mongodb.com/manual/administration/production-notes/#storage)