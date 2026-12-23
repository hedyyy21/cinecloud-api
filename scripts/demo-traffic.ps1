$ErrorActionPreference = "Stop"
$baseUrl = "http://localhost:8080"

function Send-Request {
    param(
        [string]$Url,
        [string]$ExpectedStatus
    )

    $status = curl.exe -sS --max-time 5 -o NUL -w "%{http_code}" $Url

    if ($LASTEXITCODE -ne 0 -or $status -ne $ExpectedStatus) {
        throw "Requete en echec : $Url - HTTP $status"
    }
}

Write-Host "=== Generation de trafic CineCloud ===" -ForegroundColor Cyan
Write-Host "Duree approximative : 1 minute"

for ($i = 1; $i -le 60; $i++) {

    Send-Request "$baseUrl/movies?query=avatar" "200"
    Send-Request "$baseUrl/stats/years" "200"
    Send-Request "$baseUrl/movies?query=xyz" "404"

    Write-Progress -Activity "Generation de trafic" `
        -Status "$i / 60 cycles" `
        -PercentComplete ($i / 60 * 100)

    Start-Sleep -Seconds 1
}

Write-Progress -Activity "Generation de trafic" -Completed

Write-Host ""
Write-Host "120 requetes valides" -ForegroundColor Green
Write-Host "60 erreurs HTTP 404 volontaires" -ForegroundColor Yellow
Write-Host "180 requetes au total"
Write-Host "Consultez Grafana : http://localhost:3000/d/cinecloud-api/" -ForegroundColor Cyan