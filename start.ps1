# Скрипт для запуска приложения
Write-Host "Запуск веб-службы..." -ForegroundColor Cyan
Write-Host "После запуска приложение будет доступно на:" -ForegroundColor Yellow
Write-Host "  HTTP:  http://localhost:5000" -ForegroundColor Green
Write-Host "  HTTPS: https://localhost:5001" -ForegroundColor Green
Write-Host ""
Write-Host "Для остановки нажмите Ctrl+C" -ForegroundColor Yellow
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

dotnet run --project Pr1.MinWebService.csproj
