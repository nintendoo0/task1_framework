# Простые примеры запросов для быстрого тестирования
# Запускайте эти команды в PowerShell после запуска приложения

# =====================================================
# БАЗОВЫЙ URL (измените если нужно)
# =====================================================
$baseUrl = "http://localhost:5000"

Write-Host "Базовый URL: $baseUrl" -ForegroundColor Cyan
Write-Host ""

# =====================================================
# 1. Получить список всех элементов
# =====================================================
Write-Host "1. Получить список всех элементов:" -ForegroundColor Yellow
Write-Host "   GET /api/items" -ForegroundColor Gray
Write-Host ""
Write-Host "Команда:" -ForegroundColor Cyan
Write-Host 'Invoke-RestMethod -Uri "http://localhost:5000/api/items"' -ForegroundColor White
Write-Host ""
Write-Host "или короче:" -ForegroundColor Cyan
Write-Host 'irm http://localhost:5000/api/items' -ForegroundColor White
Write-Host ""
Write-Host "---" -ForegroundColor DarkGray
Write-Host ""

# =====================================================
# 2. Создать новый элемент
# =====================================================
Write-Host "2. Создать новый элемент:" -ForegroundColor Yellow
Write-Host "   POST /api/items" -ForegroundColor Gray
Write-Host ""
Write-Host "Команда:" -ForegroundColor Cyan
Write-Host @'
$item = Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
    -Method Post `
    -ContentType "application/json" `
    -Body '{"name": "Ноутбук Dell", "price": 85000.00}'

$item
'@ -ForegroundColor White
Write-Host ""
Write-Host "Сохраните ID для следующих команд:" -ForegroundColor Cyan
Write-Host '$itemId = $item.id' -ForegroundColor White
Write-Host ""
Write-Host "---" -ForegroundColor DarkGray
Write-Host ""

# =====================================================
# 3. Получить элемент по ID
# =====================================================
Write-Host "3. Получить элемент по ID:" -ForegroundColor Yellow
Write-Host "   GET /api/items/{id}" -ForegroundColor Gray
Write-Host ""
Write-Host "Команда (используйте ID из предыдущего шага):" -ForegroundColor Cyan
Write-Host 'Invoke-RestMethod -Uri "http://localhost:5000/api/items/$itemId"' -ForegroundColor White
Write-Host ""
Write-Host "---" -ForegroundColor DarkGray
Write-Host ""

# =====================================================
# 4. Проверка валидации: пустое имя
# =====================================================
Write-Host "4. Проверка валидации (пустое имя):" -ForegroundColor Yellow
Write-Host "   Должна вернуться ошибка 400" -ForegroundColor Gray
Write-Host ""
Write-Host "Команда:" -ForegroundColor Cyan
Write-Host @'
try {
    Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
        -Method Post `
        -ContentType "application/json" `
        -Body '{"name": "", "price": 100}'
} catch {
    $error = $_.ErrorDetails.Message | ConvertFrom-Json
    Write-Host "Код ошибки: $($error.code)" -ForegroundColor Red
    Write-Host "Сообщение: $($error.message)" -ForegroundColor Red
    Write-Host "RequestId: $($error.requestId)" -ForegroundColor Yellow
}
'@ -ForegroundColor White
Write-Host ""
Write-Host "---" -ForegroundColor DarkGray
Write-Host ""

# =====================================================
# 5. Проверка валидации: отрицательная цена
# =====================================================
Write-Host "5. Проверка валидации (отрицательная цена):" -ForegroundColor Yellow
Write-Host "   Должна вернуться ошибка 400" -ForegroundColor Gray
Write-Host ""
Write-Host "Команда:" -ForegroundColor Cyan
Write-Host @'
try {
    Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
        -Method Post `
        -ContentType "application/json" `
        -Body '{"name": "Товар", "price": -50}'
} catch {
    $error = $_.ErrorDetails.Message | ConvertFrom-Json
    Write-Host "Код ошибки: $($error.code)" -ForegroundColor Red
    Write-Host "Сообщение: $($error.message)" -ForegroundColor Red
    Write-Host "RequestId: $($error.requestId)" -ForegroundColor Yellow
}
'@ -ForegroundColor White
Write-Host ""
Write-Host "---" -ForegroundColor DarkGray
Write-Host ""

# =====================================================
# 6. Проверка ошибки 404: несуществующий элемент
# =====================================================
Write-Host "6. Проверка ошибки 404 (несуществующий элемент):" -ForegroundColor Yellow
Write-Host "   Должна вернуться ошибка 404" -ForegroundColor Gray
Write-Host ""
Write-Host "Команда:" -ForegroundColor Cyan
Write-Host @'
try {
    $fakeId = [Guid]::NewGuid()
    Invoke-RestMethod -Uri "http://localhost:5000/api/items/$fakeId"
} catch {
    $error = $_.ErrorDetails.Message | ConvertFrom-Json
    Write-Host "Код ошибки: $($error.code)" -ForegroundColor Red
    Write-Host "Сообщение: $($error.message)" -ForegroundColor Red
    Write-Host "RequestId: $($error.requestId)" -ForegroundColor Yellow
}
'@ -ForegroundColor White
Write-Host ""
Write-Host "---" -ForegroundColor DarkGray
Write-Host ""

# =====================================================
# 7. Проверка заголовка X-Request-Id
# =====================================================
Write-Host "7. Проверка заголовка X-Request-Id:" -ForegroundColor Yellow
Write-Host "   Каждый ответ должен содержать уникальный ID" -ForegroundColor Gray
Write-Host ""
Write-Host "Команда:" -ForegroundColor Cyan
Write-Host @'
$response = Invoke-WebRequest -Uri "http://localhost:5000/api/items"
Write-Host "X-Request-Id: $($response.Headers['X-Request-Id'])" -ForegroundColor Green
'@ -ForegroundColor White
Write-Host ""
Write-Host "---" -ForegroundColor DarkGray
Write-Host ""

# =====================================================
# 8. Создание нескольких элементов
# =====================================================
Write-Host "8. Создание нескольких элементов:" -ForegroundColor Yellow
Write-Host "   Создаем несколько товаров для проверки сортировки" -ForegroundColor Gray
Write-Host ""
Write-Host "Команда:" -ForegroundColor Cyan
Write-Host @'
$items = @(
    @{name="Клавиатура Logitech"; price=3500},
    @{name="Мышь Razer"; price=1200},
    @{name="Монитор Samsung"; price=25000},
    @{name="Веб-камера Logitech"; price=5500}
)

foreach ($item in $items) {
    $body = $item | ConvertTo-Json
    $result = Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
        -Method Post `
        -ContentType "application/json" `
        -Body $body
    Write-Host "Создан: $($result.name) - $($result.price) руб." -ForegroundColor Green
}

# Проверяем список (должен быть отсортирован по имени)
Write-Host "`nСписок элементов (отсортирован по имени):" -ForegroundColor Cyan
$list = Invoke-RestMethod -Uri "http://localhost:5000/api/items"
$list | ForEach-Object { Write-Host "  - $($_.name)" }
'@ -ForegroundColor White
Write-Host ""
Write-Host "---" -ForegroundColor DarkGray
Write-Host ""

# =====================================================
# 9. Передача собственного Request-Id
# =====================================================
Write-Host "9. Передача собственного Request-Id:" -ForegroundColor Yellow
Write-Host "   Клиент может передать свой ID запроса" -ForegroundColor Gray
Write-Host ""
Write-Host "Команда:" -ForegroundColor Cyan
Write-Host @'
$myRequestId = "my-custom-request-id-123"
$response = Invoke-WebRequest -Uri "http://localhost:5000/api/items" `
    -Headers @{"X-Request-Id" = $myRequestId}

Write-Host "Отправленный Request-Id: $myRequestId" -ForegroundColor Yellow
Write-Host "Возвращенный Request-Id: $($response.Headers['X-Request-Id'])" -ForegroundColor Green
'@ -ForegroundColor White
Write-Host ""
Write-Host "---" -ForegroundColor DarkGray
Write-Host ""

# =====================================================
# 10. Комплексный сценарий
# =====================================================
Write-Host "10. Комплексный сценарий (создать и получить):" -ForegroundColor Yellow
Write-Host ""
Write-Host "Команда:" -ForegroundColor Cyan
Write-Host @'
# Создаем элемент
Write-Host "Создаем элемент..." -ForegroundColor Cyan
$newItem = Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
    -Method Post `
    -ContentType "application/json" `
    -Body '{"name": "Наушники Sony", "price": 7500}' `
    -ResponseHeadersVariable headers

Write-Host "Создан элемент:" -ForegroundColor Green
Write-Host "  ID: $($newItem.id)"
Write-Host "  Имя: $($newItem.name)"
Write-Host "  Цена: $($newItem.price) руб."
Write-Host "  Location: $($headers.Location)"

# Получаем элемент по ID
Write-Host "`nПолучаем элемент по ID..." -ForegroundColor Cyan
$retrieved = Invoke-RestMethod -Uri "http://localhost:5000/api/items/$($newItem.id)"

Write-Host "Получен элемент:" -ForegroundColor Green
Write-Host "  ID: $($retrieved.id)"
Write-Host "  Имя: $($retrieved.name)"
Write-Host "  Цена: $($retrieved.price) руб."

# Проверяем что элемент в списке
Write-Host "`nПроверяем список..." -ForegroundColor Cyan
$list = Invoke-RestMethod -Uri "http://localhost:5000/api/items"
$found = $list | Where-Object { $_.id -eq $newItem.id }

if ($found) {
    Write-Host "Элемент найден в списке ✓" -ForegroundColor Green
} else {
    Write-Host "Элемент НЕ найден в списке ✗" -ForegroundColor Red
}
'@ -ForegroundColor White
Write-Host ""
Write-Host "---" -ForegroundColor DarkGray
Write-Host ""

# =====================================================
# CURL примеры (для Linux/Mac/Git Bash)
# =====================================================
Write-Host ""
Write-Host "=================================================" -ForegroundColor Cyan
Write-Host "ПРИМЕРЫ С ИСПОЛЬЗОВАНИЕМ CURL" -ForegroundColor Cyan
Write-Host "=================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Получить список:" -ForegroundColor Yellow
Write-Host 'curl http://localhost:5000/api/items' -ForegroundColor White
Write-Host ""

Write-Host "Создать элемент:" -ForegroundColor Yellow
Write-Host @'
curl -X POST http://localhost:5000/api/items \
  -H "Content-Type: application/json" \
  -d '{"name": "Товар", "price": 1000}'
'@ -ForegroundColor White
Write-Host ""

Write-Host "Получить по ID:" -ForegroundColor Yellow
Write-Host 'curl http://localhost:5000/api/items/{id}' -ForegroundColor White
Write-Host ""

Write-Host "Проверка валидации (пустое имя):" -ForegroundColor Yellow
Write-Host @'
curl -X POST http://localhost:5000/api/items \
  -H "Content-Type: application/json" \
  -d '{"name": "", "price": 100}'
'@ -ForegroundColor White
Write-Host ""

Write-Host "Проверка валидации (отрицательная цена):" -ForegroundColor Yellow
Write-Host @'
curl -X POST http://localhost:5000/api/items \
  -H "Content-Type: application/json" \
  -d '{"name": "Товар", "price": -50}'
'@ -ForegroundColor White
Write-Host ""

# =====================================================
# Информация о логах
# =====================================================
Write-Host ""
Write-Host "=================================================" -ForegroundColor Cyan
Write-Host "ЧТО ПРОВЕРИТЬ В ЛОГАХ ПРИЛОЖЕНИЯ" -ForegroundColor Cyan
Write-Host "=================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "После выполнения запросов проверьте консоль приложения." -ForegroundColor White
Write-Host "Должны быть записи вида:" -ForegroundColor White
Write-Host ""
Write-Host 'info: Pr1.MinWebService.Middlewares.TimingAndLogMiddleware[0]' -ForegroundColor Gray
Write-Host '      Запрос обработан. requestId=abc123 method=GET path=/api/items status=200 timeMs=5' -ForegroundColor Gray
Write-Host ""
Write-Host "Убедитесь что логи содержат:" -ForegroundColor Yellow
Write-Host "  ✓ requestId" -ForegroundColor Green
Write-Host "  ✓ HTTP метод (GET, POST)" -ForegroundColor Green
Write-Host "  ✓ Путь запроса" -ForegroundColor Green
Write-Host "  ✓ Статус ответа" -ForegroundColor Green
Write-Host "  ✓ Время выполнения (timeMs)" -ForegroundColor Green
Write-Host ""

Write-Host "=================================================" -ForegroundColor Cyan
Write-Host "Для автоматического тестирования запустите:" -ForegroundColor Cyan
Write-Host "  .\test.ps1" -ForegroundColor White
Write-Host "=================================================" -ForegroundColor Cyan
Write-Host ""
