# CineCloud API

Projet final de Cloud Computing - ESEO M1 2026-2027.

## 1. Présentation du projet

CineCloud API est un prototype d'API REST permettant de rechercher des films par titre et de consulter des statistiques sur leur année de sortie.

Le service répond au besoin d'un utilisateur souhaitant explorer rapidement un catalogue de films.

L'objectif du projet est de développer une application conteneurisée, reproductible et observable grâce à Docker Compose, Prometheus et Grafana.

## 2. Technologies utilisées

- Python 3.12
- FastAPI 0.115.12
- Uvicorn 0.34.2
- Prometheus Client 0.22.1
- Docker et Docker Compose
- Prometheus 3.5.0
- Grafana 12.1.1
- Git et GitHub

## 3. Architecture

```mermaid
flowchart TD
    U[Utilisateur]

    subgraph Docker Compose
        API[FastAPI - port 8000]
        CSV[(movies.csv)]
        P[Prometheus - port 9090]
        G[Grafana - port 3000]

        API -->|Lecture des données| CSV
        P -->|Collecte /metrics toutes les 5 s| API
        G -->|Requêtes PromQL| P
    end

    U -->|HTTP port 8080| API
    U -->|HTTP port 9090| P
    U -->|HTTP port 3000| G
```

Les services communiquent sur le réseau interne Docker Compose à l'aide de leurs noms :

- Prometheus collecte les métriques sur `api:8000/metrics`.
- Grafana interroge Prometheus sur `http://prometheus:9090`.
- Les ports externes sont accessibles uniquement depuis la machine locale.

## 4. Données

Le fichier `data/movies.csv` contient 15 films fictifs créés pour ce projet.

Les données sont entièrement synthétiques et ne représentent pas un catalogue cinématographique réel.

Champs disponibles :

| Champ | Description |
|---|---|
| id | Identifiant unique |
| title | Titre du film |
| release_date | Date de sortie |
| genre | Genre cinématographique |
| rating | Note fictive sur 10 |

Source : données synthétiques originales préparées pour le projet CineCloud API.

Conditions d'utilisation : l'échantillon est fourni pour reproduire et tester le projet. Aucun dataset externe Kaggle ou TMDB n'est redistribué.

Le mode démonstration ne nécessite aucun compte, jeton d'accès ou téléchargement de données supplémentaire.

## 5. Prérequis

- Docker
- Docker Compose V2
- Git
- PowerShell et curl pour les scripts de démonstration Windows

Aucune installation locale de Python n'est nécessaire pour démarrer la stack.

## 6. Démarrage

Cloner le dépôt GitHub, puis ouvrir un terminal à la racine du projet.

Vérifier la configuration :

```bash
docker compose config
```

Construire et démarrer les services :

```bash
docker compose up --build -d
```

Vérifier leur état :

```bash
docker compose ps
```

Attendre que le service API soit healthy.

## 7. Accès aux services

| Service | URL |
|---|---|
| API | http://localhost:8080 |
| Swagger | http://localhost:8080/docs |
| Santé | http://localhost:8080/health |
| Métriques | http://localhost:8080/metrics |
| Prometheus | http://localhost:9090 |
| Grafana | http://localhost:3000 |

## 8. Routes API

### GET /health

Vérifie la disponibilité de l'API.

Code HTTP attendu : 200.

```json
{
  "status": "ok"
}
```

### GET /movies

Recherche les films par titre.

Paramètres :

- `query` : texte recherché dans le titre, sans distinction de casse.
- `limit` : nombre maximal de résultats retournés, entre 1 et 100 (10 par défaut).

Le champ `count` indique le nombre total de films correspondant à la recherche avant application de la limite.

Exemple :

```bash
curl -i "http://localhost:8080/movies?query=avatar"
```

Sous Windows PowerShell, utiliser `curl.exe`.

Code HTTP attendu : 200.

```json
{
  "count": 2,
  "movies": [
    {
      "id": 1,
      "title": "Avatar de Mars",
      "release_date": "2020-03-15",
      "genre": "Science Fiction",
      "rating": 8.2
    },
    {
      "id": 2,
      "title": "Les Avatars du Temps",
      "release_date": "2021-06-22",
      "genre": "Science Fiction",
      "rating": 7.8
    }
  ]
}
```

### GET /stats/years

Calcule le nombre de films par année.

```bash
curl "http://localhost:8080/stats/years"
```

Code HTTP attendu : 200.

```json
{
  "total_movies": 15,
  "statistics": [
    {"year": 2020, "count": 2},
    {"year": 2021, "count": 2},
    {"year": 2022, "count": 3},
    {"year": 2023, "count": 3},
    {"year": 2024, "count": 3},
    {"year": 2025, "count": 2}
  ]
}
```

### Gestion des erreurs

Film introuvable :

```bash
curl -i "http://localhost:8080/movies?query=xyz"
```

Code HTTP attendu : 404.

```json
{
  "detail": "Aucun film trouve"
}
```

Paramètre invalide :

```bash
curl -i "http://localhost:8080/movies?limit=0"
```

Code HTTP attendu : 422.

## 9. Monitoring avec Prometheus

Prometheus collecte les métriques de l'API toutes les 5 secondes.

Métriques principales :

- `http_requests_total` : compteur des requêtes métier avec les labels route et status.
- `http_request_duration_seconds` : histogramme des durées de traitement.

Seules les routes métier `/movies` et `/stats/years` sont instrumentées.

Les routes techniques `/health`, `/metrics` et `/docs` sont exclues afin de ne pas fausser les statistiques de trafic.

Vérifier la cible :

http://localhost:9090/targets

La cible API doit être UP.

Requête PromQL de vérification :

```promql
up{job="api"}
```

Résultat attendu : 1.

## 10. Monitoring avec Grafana

Accéder à http://localhost:3000.

Lors du premier démarrage avec un volume neuf, utiliser les identifiants par défaut de Grafana (admin/admin), puis modifier le mot de passe si demandé.

La source Prometheus et le dashboard sont automatiquement configurés par provisioning.

Dashboard :

http://localhost:3000/d/cinecloud-api/

### Panneau 1 : trafic HTTP

```promql
sum(rate(http_requests_total{job="api"}[1m]))
```

Nombre moyen de requêtes par seconde.

### Panneau 2 : erreurs HTTP

```promql
sum(rate(http_requests_total{job="api",status=~"[45].."}[1m]))
```

Nombre moyen de requêtes en erreur par seconde.

### Panneau 3 : latence p95

```promql
histogram_quantile(0.95, sum by (le) (
  rate(http_request_duration_seconds_bucket{job="api"}[1m])
))
```

Estimation du 95e percentile des durées de traitement, exprimée en secondes et affichée avec une unité adaptée par Grafana.

## 11. Tests et démonstration

### Test de validation

Depuis PowerShell :

```powershell
.\scripts\smoke-test.ps1
```

Le script vérifie les fonctionnalités principales, les erreurs HTTP et la disponibilité des métriques.

### Génération de trafic

```powershell
.\scripts\demo-traffic.ps1
```

Ce script génère 180 requêtes pendant environ une minute :

- 120 requêtes valides.
- 60 requêtes volontairement en erreur HTTP 404.

Si PowerShell bloque les scripts locaux :

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\smoke-test.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\demo-traffic.ps1
```

Alternative sous Linux ou macOS avec curl :

```bash
for i in $(seq 1 60); do
  curl -sS -o /dev/null "http://localhost:8080/movies?query=avatar"
  curl -sS -o /dev/null "http://localhost:8080/stats/years"
  curl -sS -o /dev/null "http://localhost:8080/movies?query=xyz"
  sleep 1
done
```

Ouvrir Grafana et sélectionner les 5 dernières minutes.

Les trois panneaux doivent présenter du trafic, un signal d'erreur et une latence mesurée. Attendre plusieurs collectes Prometheus si nécessaire.

## 12. Résultats et preuves

Lors de la démonstration locale :

- Le trafic a atteint environ 2,7 requêtes par seconde.
- Les erreurs ont atteint environ 0,9 requête par seconde.
- La latence p95 estimée était proche de 4,7 ms.

Ces résultats sont propres aux conditions du test effectué.

![Dashboard Grafana](docs/grafana-dashboard.png)

Autres preuves :

- [Réponse API valide](docs/api-success.png)
- [Erreur HTTP 404](docs/api-error.png)
- [Cible Prometheus UP](docs/prometheus-up.png)
- [Résultat des tests](docs/smoke-test.png)
- [État des conteneurs](docs/docker-compose.png)
- [Interprétation détaillée](docs/interpretation.md)

## 13. Arrêt des services

```bash
docker compose down
```

Les volumes Prometheus et Grafana sont conservés pour permettre la réutilisation des données lors d'un prochain démarrage.

## 14. Conclusion

CineCloud API démontre le déploiement local d'une API conteneurisée et observable.

Docker Compose assure l'orchestration des services, Prometheus collecte les métriques et Grafana permet de visualiser le comportement de l'application.

Le projet peut être reproduit à partir du dépôt GitHub sans nécessiter de compte cloud payant.