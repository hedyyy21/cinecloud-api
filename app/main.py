import csv
from pathlib import Path
from collections import Counter

from fastapi import FastAPI, HTTPException, Query
from time import perf_counter

from fastapi import Request, Response

from prometheus_client import (
    Counter as PrometheusCounter,
    Histogram,
    generate_latest,
    CONTENT_TYPE_LATEST
)

app = FastAPI(
    title="CineCloud API",
    description="API de recherche et de statistiques de films",
    version="1.0.0"
)

# Metriques Prometheus
REQUEST_COUNT = PrometheusCounter(
    "http_requests_total",
    "Nombre de requetes HTTP",
    ["route", "status"]
)

REQUEST_DURATION = Histogram(
    "http_request_duration_seconds",
    "Duree des requetes HTTP en secondes",
    ["route"]
)


# Middleware de monitoring
@app.middleware("http")
async def monitor_requests(request: Request, call_next):
    route = request.url.path

    # Mesurer uniquement les routes metier
    if route not in ["/movies", "/stats/years"]:
        return await call_next(request)

    start_time = perf_counter()
    status = 500

    try:
        response = await call_next(request)
        status = response.status_code
        return response

    finally:
        duration = perf_counter() - start_time

        REQUEST_COUNT.labels(
            route=route,
            status=str(status)
        ).inc()

        REQUEST_DURATION.labels(
            route=route
        ).observe(duration)


# Exposition des metriques
@app.get("/metrics", include_in_schema=False)
def metrics():
    return Response(
        content=generate_latest(),
        headers={"Content-Type": CONTENT_TYPE_LATEST}
    )

# Chemin vers le fichier CSV
DATA_PATH = Path(__file__).resolve().parent.parent / "data" / "movies.csv"


# Chargement des films
def load_movies():
    movies = []

    with open(DATA_PATH, encoding="utf-8-sig") as file:
        reader = csv.DictReader(file)

        for row in reader:
            movies.append({
                "id": int(row["id"]),
                "title": row["title"],
                "release_date": row["release_date"],
                "genre": row["genre"],
                "rating": float(row["rating"])
            })

    return movies


movies = load_movies()


# Route technique : verifier la sante de l'API
@app.get("/health")
def health():
    return {"status": "ok"}


# Route metier 1 : rechercher des films
@app.get("/movies")
def search_movies(
    query: str = Query(default="", max_length=100),
    limit: int = Query(default=10, ge=1, le=100)
):
    results = [
        movie for movie in movies
        if query.strip().lower() in movie["title"].lower()
    ]

    if not results:
        raise HTTPException(
            status_code=404,
            detail="Aucun film trouve"
        )

    return {
        "count": len(results),
        "movies": results[:limit]
    }


# Route metier 2 : statistiques par annee
@app.get("/stats/years")
def stats_by_year():
    counts = Counter(
        movie["release_date"][:4]
        for movie in movies
    )

    return {
        "total_movies": len(movies),
        "statistics": [
            {"year": int(year), "count": count}
            for year, count in sorted(counts.items())
        ]
    }