$ErrorActionPreference = "Stop"
$baseUrl = "http://localhost:8080"

Write-Host "=== Tests CineCloud API ===" -ForegroundColor Cyan

# Test 1 : disponibilite de l'API
$health = Invoke-RestMethod "$baseUrl/health"

if ($health.status -ne "ok") {
    throw "Le test de sante a echoue."
}

Write-Host "[OK] API disponible" -ForegroundColor Green

# Test 2 : recherche de films
$movies = Invoke-RestMethod "$baseUrl/movies?query=avatar"

if ($movies.count -ne 2) {
    throw "Le resultat de recherche est incorrect."
}

Write-Host "[OK] Recherche : 2 films trouves" -ForegroundColor Green

# Test 3 : statistiques
$stats = Invoke-RestMethod "$baseUrl/stats/years"

if ($stats.total_movies -ne 15) {
    throw "Le nombre total de films est incorrect."
}

Write-Host "[OK] Statistiques : 15 films" -ForegroundColor Green

# Test 4 : film introuvable
$status = curl.exe -sS -o NUL -w "%{http_code}" "$baseUrl/movies?query=xyz"

if ($LASTEXITCODE -ne 0 -or $status -ne "404") {
    throw "Le code HTTP 404 etait attendu."
}

Write-Host "[OK] Film introuvable : HTTP 404" -ForegroundColor Green

# Test 5 : parametre invalide
$status = curl.exe -sS -o NUL -w "%{http_code}" "$baseUrl/movies?limit=0"

if ($LASTEXITCODE -ne 0 -or $status -ne "422") {
    throw "Le code HTTP 422 etait attendu."
}

Write-Host "[OK] Parametre invalide : HTTP 422" -ForegroundColor Green

# Test 6 : exposition des metriques
$metrics = (Invoke-WebRequest -UseBasicParsing "$baseUrl/metrics").Content

if ($metrics -notmatch "http_requests_total" -or
    $metrics -notmatch "http_request_duration_seconds_bucket") {
    throw "Les metriques sont manquantes."
}

Write-Host "[OK] Metriques Prometheus disponibles" -ForegroundColor Green

Write-Host ""
Write-Host "Tous les tests sont passes !" -ForegroundColor Green