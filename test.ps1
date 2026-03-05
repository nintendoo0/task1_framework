# Test script for web service
# Run after starting the application (dotnet run)

param(
    [string]$BaseUrl = "http://localhost:5000"
)

$ErrorActionPreference = "Continue"

Write-Host "=================================================" -ForegroundColor Cyan
Write-Host "  Web Service Testing" -ForegroundColor Cyan
Write-Host "  Base URL: $BaseUrl" -ForegroundColor Cyan
Write-Host "=================================================" -ForegroundColor Cyan
Write-Host ""

# Test counters
$totalTests = 0
$passedTests = 0
$failedTests = 0

function Test-Scenario {
    param(
        [string]$Name,
        [scriptblock]$Test
    )
    
    $script:totalTests++
    Write-Host "[$script:totalTests] $Name" -ForegroundColor Yellow
    
    try {
        $result = & $Test
        if ($result) {
            Write-Host "    PASS" -ForegroundColor Green
            $script:passedTests++
        } else {
            Write-Host "    FAIL" -ForegroundColor Red
            $script:failedTests++
        }
    } catch {
        Write-Host "    FAIL: $_" -ForegroundColor Red
        $script:failedTests++
    }
    
    Write-Host ""
}

# =====================================================
# Тест 1: Получение пустого списка
# =====================================================
Test-Scenario "Получение пустого списка при старте" {
    $list = Invoke-RestMethod -Uri "$BaseUrl/api/items" -Method Get
    if ($list -is [array] -and $list.Count -eq 0) {
        Write-Host "    Список пустой: ✓" -ForegroundColor Gray
        return $true
    } else {
        Write-Host "    Список не пустой или не массив" -ForegroundColor Gray
        return $false
    }
}

# =====================================================
# Тест 2: Создание элемента с корректными данными
# =====================================================
Test-Scenario "Создание элемента с корректными данными" {
    $response = Invoke-RestMethod -Uri "$BaseUrl/api/items" `
        -Method Post `
        -ContentType "application/json" `
        -Body '{"name": "Ноутбук ASUS", "price": 75000.00}' `
        -ResponseHeadersVariable headers
    
    if ($response.id -and $response.name -eq "Ноутбук ASUS" -and $response.price -eq 75000.0) {
        Write-Host "    ID: $($response.id)" -ForegroundColor Gray
        Write-Host "    Location: $($headers.Location)" -ForegroundColor Gray
        $script:createdItemId = $response.id
        return $true
    }
    return $false
}

# =====================================================
# Тест 3: Получение элемента по ID
# =====================================================
Test-Scenario "Получение элемента по ID" {
    if (-not $script:createdItemId) {
        Write-Host "    Нет ID для проверки" -ForegroundColor Gray
        return $false
    }
    
    $item = Invoke-RestMethod -Uri "$BaseUrl/api/items/$($script:createdItemId)" -Method Get
    
    if ($item.id -eq $script:createdItemId -and $item.name -eq "Ноутбук ASUS") {
        Write-Host "    Элемент получен корректно" -ForegroundColor Gray
        return $true
    }
    return $false
}

# =====================================================
# Тест 4: Создание нескольких элементов
# =====================================================
Test-Scenario "Создание нескольких элементов" {
    $items = @(
        @{name="Клавиатура Logitech"; price=3500.00},
        @{name="Мышь Razer"; price=1200.00},
        @{name="Монитор Dell"; price=25000.00}
    )
    
    $success = $true
    foreach ($item in $items) {
        $body = $item | ConvertTo-Json
        $response = Invoke-RestMethod -Uri "$BaseUrl/api/items" `
            -Method Post `
            -ContentType "application/json" `
            -Body $body
        
        if (-not $response.id) {
            $success = $false
            break
        }
    }
    
    if ($success) {
        Write-Host "    Все элементы созданы" -ForegroundColor Gray
    }
    return $success
}

# =====================================================
# Тест 5: Проверка списка и сортировки
# =====================================================
Test-Scenario "Проверка списка элементов и сортировки" {
    $list = Invoke-RestMethod -Uri "$BaseUrl/api/items" -Method Get
    
    if ($list.Count -ge 4) {
        Write-Host "    Количество элементов: $($list.Count)" -ForegroundColor Gray
        
        # Проверка сортировки
        $names = $list | ForEach-Object { $_.name }
        $sortedNames = $names | Sort-Object
        
        $isSorted = $true
        for ($i = 0; $i -lt $names.Count; $i++) {
            if ($names[$i] -ne $sortedNames[$i]) {
                $isSorted = $false
                break
            }
        }
        
        if ($isSorted) {
            Write-Host "    Список отсортирован: ✓" -ForegroundColor Gray
            Write-Host "    Первый элемент: $($names[0])" -ForegroundColor Gray
        } else {
            Write-Host "    Список не отсортирован" -ForegroundColor Gray
        }
        
        return $list.Count -ge 4 -and $isSorted
    }
    return $false
}

# =====================================================
# Тест 6: Валидация - пустое имя
# =====================================================
Test-Scenario "Валидация: пустое имя" {
    try {
        Invoke-RestMethod -Uri "$BaseUrl/api/items" `
            -Method Post `
            -ContentType "application/json" `
            -Body '{"name": "", "price": 100.00}'
        
        Write-Host "    Ошибка не возникла (неожиданно)" -ForegroundColor Gray
        return $false
    } catch {
        $error = $_.ErrorDetails.Message | ConvertFrom-Json
        $statusCode = $_.Exception.Response.StatusCode.value__
        
        if ($statusCode -eq 400 -and $error.code -eq "validation" -and $error.requestId) {
            Write-Host "    Статус: 400 ✓" -ForegroundColor Gray
            Write-Host "    Код: $($error.code) ✓" -ForegroundColor Gray
            Write-Host "    Сообщение: $($error.message)" -ForegroundColor Gray
            Write-Host "    RequestId: $($error.requestId) ✓" -ForegroundColor Gray
            return $true
        }
        return $false
    }
}

# =====================================================
# Тест 7: Валидация - имя из пробелов
# =====================================================
Test-Scenario "Валидация: имя из пробелов" {
    try {
        Invoke-RestMethod -Uri "$BaseUrl/api/items" `
            -Method Post `
            -ContentType "application/json" `
            -Body '{"name": "   ", "price": 100.00}'
        
        return $false
    } catch {
        $error = $_.ErrorDetails.Message | ConvertFrom-Json
        $statusCode = $_.Exception.Response.StatusCode.value__
        
        if ($statusCode -eq 400 -and $error.code -eq "validation") {
            Write-Host "    Валидация сработала корректно ✓" -ForegroundColor Gray
            return $true
        }
        return $false
    }
}

# =====================================================
# Тест 8: Валидация - отрицательная цена
# =====================================================
Test-Scenario "Валидация: отрицательная цена" {
    try {
        Invoke-RestMethod -Uri "$BaseUrl/api/items" `
            -Method Post `
            -ContentType "application/json" `
            -Body '{"name": "Товар", "price": -100.00}'
        
        return $false
    } catch {
        $error = $_.ErrorDetails.Message | ConvertFrom-Json
        $statusCode = $_.Exception.Response.StatusCode.value__
        
        if ($statusCode -eq 400 -and $error.code -eq "validation" -and $error.message -like "*отрицательным*") {
            Write-Host "    Статус: 400, Код: validation ✓" -ForegroundColor Gray
            Write-Host "    Сообщение: $($error.message)" -ForegroundColor Gray
            return $true
        }
        return $false
    }
}

# =====================================================
# Тест 9: Создание элемента с нулевой ценой
# =====================================================
Test-Scenario "Создание элемента с нулевой ценой (должно пройти)" {
    $response = Invoke-RestMethod -Uri "$BaseUrl/api/items" `
        -Method Post `
        -ContentType "application/json" `
        -Body '{"name": "Бесплатный товар", "price": 0}'
    
    if ($response.id -and $response.price -eq 0) {
        Write-Host "    Элемент создан с ценой 0 ✓" -ForegroundColor Gray
        return $true
    }
    return $false
}

# =====================================================
# Тест 10: Ошибка 404 для несуществующего элемента
# =====================================================
Test-Scenario "Ошибка 404 для несуществующего элемента" {
    $fakeId = [Guid]::NewGuid()
    
    try {
        Invoke-RestMethod -Uri "$BaseUrl/api/items/$fakeId" -Method Get
        
        Write-Host "    Элемент найден (неожиданно)" -ForegroundColor Gray
        return $false
    } catch {
        $error = $_.ErrorDetails.Message | ConvertFrom-Json
        $statusCode = $_.Exception.Response.StatusCode.value__
        
        if ($statusCode -eq 404 -and $error.code -eq "not_found" -and $error.requestId) {
            Write-Host "    Статус: 404 ✓" -ForegroundColor Gray
            Write-Host "    Код: not_found ✓" -ForegroundColor Gray
            Write-Host "    RequestId: $($error.requestId) ✓" -ForegroundColor Gray
            return $true
        }
        return $false
    }
}

# =====================================================
# Тест 11: Проверка заголовка X-Request-Id
# =====================================================
Test-Scenario "Проверка заголовка X-Request-Id" {
    $response = Invoke-WebRequest -Uri "$BaseUrl/api/items" -Method Get
    
    $requestId = $response.Headers["X-Request-Id"]
    
    if ($requestId -and $requestId.Count -gt 0) {
        Write-Host "    X-Request-Id: $($requestId[0]) ✓" -ForegroundColor Gray
        return $true
    }
    return $false
}

# =====================================================
# Тест 12: Использование собственного Request-Id
# =====================================================
Test-Scenario "Использование собственного Request-Id" {
    $myRequestId = "test-request-12345"
    
    $response = Invoke-WebRequest -Uri "$BaseUrl/api/items" `
        -Method Get `
        -Headers @{"X-Request-Id" = $myRequestId}
    
    $returnedRequestId = $response.Headers["X-Request-Id"]
    
    if ($returnedRequestId -contains $myRequestId) {
        Write-Host "    Request-Id сохранен: $myRequestId ✓" -ForegroundColor Gray
        return $true
    } else {
        Write-Host "    Request-Id не совпадает: $returnedRequestId" -ForegroundColor Gray
        return $false
    }
}

# =====================================================
# Тест 13: Trim пробелов в имени
# =====================================================
Test-Scenario "Trim пробелов в начале и конце имени" {
    $response = Invoke-RestMethod -Uri "$BaseUrl/api/items" `
        -Method Post `
        -ContentType "application/json" `
        -Body '{"name": "  Товар с пробелами  ", "price": 500.00}'
    
    if ($response.name -eq "Товар с пробелами") {
        Write-Host "    Пробелы удалены: '$($response.name)' ✓" -ForegroundColor Gray
        return $true
    } else {
        Write-Host "    Имя: '$($response.name)'" -ForegroundColor Gray
        return $false
    }
}

# =====================================================
# Тест 14: Производительность - создание 50 элементов
# =====================================================
Test-Scenario "Производительность: создание 50 элементов" {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    
    $success = $true
    for ($i = 1; $i -le 50; $i++) {
        try {
            $body = @{name = "Товар $i"; price = $i * 10} | ConvertTo-Json
            $response = Invoke-RestMethod -Uri "$BaseUrl/api/items" `
                -Method Post `
                -ContentType "application/json" `
                -Body $body
            
            if (-not $response.id) {
                $success = $false
                break
            }
        } catch {
            $success = $false
            break
        }
    }
    
    $sw.Stop()
    
    if ($success) {
        Write-Host "    Создано 50 элементов за $($sw.ElapsedMilliseconds) мс" -ForegroundColor Gray
        Write-Host "    Среднее время: $([math]::Round($sw.ElapsedMilliseconds / 50, 2)) мс/запрос" -ForegroundColor Gray
        return $true
    }
    return $false
}

# =====================================================
# Тест 15: Финальная проверка количества элементов
# =====================================================
Test-Scenario "Финальная проверка количества элементов" {
    $list = Invoke-RestMethod -Uri "$BaseUrl/api/items" -Method Get
    
    Write-Host "    Всего элементов в системе: $($list.Count)" -ForegroundColor Gray
    
    # Ожидаем минимум 50 (из теста производительности) + несколько из других тестов
    if ($list.Count -ge 55) {
        Write-Host "    Количество соответствует ожиданиям ✓" -ForegroundColor Gray
        return $true
    } else {
        Write-Host "    Ожидалось >= 55 элементов" -ForegroundColor Gray
        return $false
    }
}

# =====================================================
# Итоговая статистика
# =====================================================
Write-Host ""
Write-Host "=================================================" -ForegroundColor Cyan
Write-Host "  ИТОГИ ТЕСТИРОВАНИЯ" -ForegroundColor Cyan
Write-Host "=================================================" -ForegroundColor Cyan
Write-Host "  Всего тестов:    $totalTests" -ForegroundColor White
Write-Host "  Успешно:         $passedTests" -ForegroundColor Green
Write-Host "  Провалено:       $failedTests" -ForegroundColor Red

if ($failedTests -eq 0) {
    Write-Host ""
    Write-Host "  🎉 ВСЕ ТЕСТЫ ПРОЙДЕНЫ УСПЕШНО! 🎉" -ForegroundColor Green
    $exitCode = 0
} else {
    Write-Host ""
    Write-Host "  ⚠️  НЕКОТОРЫЕ ТЕСТЫ НЕ ПРОШЛИ ⚠️" -ForegroundColor Red
    $exitCode = 1
}

Write-Host "=================================================" -ForegroundColor Cyan
Write-Host ""

# Проверка логов
Write-Host "Проверьте консоль приложения на наличие:" -ForegroundColor Yellow
Write-Host "  - записей с requestId" -ForegroundColor Gray
Write-Host "  - времени выполнения (timeMs)" -ForegroundColor Gray
Write-Host "  - HTTP методов и путей" -ForegroundColor Gray
Write-Host "  - статусов ответов" -ForegroundColor Gray
Write-Host ""

exit $exitCode
