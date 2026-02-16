# Сценарии тестирования веб-службы

## Содержание
1. [Запуск приложения](#запуск-приложения)
2. [Тестовые сценарии](#тестовые-сценарии)
3. [Проверка работы middleware](#проверка-работы-middleware)
4. [Анализ логов](#анализ-логов)

## Запуск приложения

### Шаг 1: Запустить веб-службу

```powershell
cd d:\task1_framework
dotnet run
```

Приложение запустится на портах:
- `http://localhost:5000`
- `https://localhost:5001`

Для всех примеров ниже используем HTTP порт 5000.

---

## Тестовые сценарии

### Сценарий 1: Получение пустого списка

**Описание:** Проверка, что при первом запуске возвращается пустой список.

**Команда PowerShell:**
```powershell
Invoke-RestMethod -Uri "http://localhost:5000/api/items" -Method Get
```

**Ожидаемый результат:**
- Статус: `200 OK`
- Тело ответа: `[]` (пустой массив)

**Проверка:** Список должен быть пустым, так как элементы еще не созданы.

---

### Сценарий 2: Создание элемента с корректными данными

**Описание:** Создание товара с валидными именем и ценой.

**Команда PowerShell:**
```powershell
$response = Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
    -Method Post `
    -ContentType "application/json" `
    -Body '{"name": "Ноутбук", "price": 75000.00}' `
    -ResponseHeadersVariable headers

$response
$headers.Location
```

**Ожидаемый результат:**
- Статус: `201 Created`
- Заголовок `Location`: `/api/items/{guid}`
- Тело ответа:
```json
{
  "id": "guid здесь",
  "name": "Ноутбук",
  "price": 75000.0
}
```

**Проверка:** Элемент создан, возвращен уникальный ID.

---

### Сценарий 3: Получение элемента по ID

**Описание:** Получение ранее созданного элемента.

**Команда PowerShell:**
```powershell
# Используем ID из предыдущего сценария
$itemId = $response.id

Invoke-RestMethod -Uri "http://localhost:5000/api/items/$itemId" -Method Get
```

**Ожидаемый результат:**
- Статус: `200 OK`
- Тело ответа содержит созданный элемент:
```json
{
  "id": "тот же guid",
  "name": "Ноутбук",
  "price": 75000.0
}
```

**Проверка:** Возвращается именно тот элемент, который был создан.

---

### Сценарий 4: Получение списка с одним элементом

**Описание:** Проверка, что созданный элемент появился в списке.

**Команда PowerShell:**
```powershell
Invoke-RestMethod -Uri "http://localhost:5000/api/items" -Method Get
```

**Ожидаемый результат:**
- Статус: `200 OK`
- Тело ответа: массив с одним элементом

**Проверка:** Список содержит созданный элемент.

---

### Сценарий 5: Создание нескольких элементов

**Описание:** Массовое создание элементов для проверки сортировки.

**Команда PowerShell:**
```powershell
# Создаем несколько элементов
$items = @(
    @{name="Клавиатура"; price=3500.00},
    @{name="Мышь"; price=1200.00},
    @{name="Монитор"; price=25000.00},
    @{name="Веб-камера"; price=5500.00}
)

foreach ($item in $items) {
    $body = $item | ConvertTo-Json
    Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
        -Method Post `
        -ContentType "application/json" `
        -Body $body
}

# Получаем список всех элементов
Invoke-RestMethod -Uri "http://localhost:5000/api/items" -Method Get
```

**Ожидаемый результат:**
- Все элементы созданы успешно (статус 201)
- Список отсортирован по имени (алфавитный порядок)
- Порядок: Веб-камера → Клавиатура → Монитор → Мышь → Ноутбук

**Проверка:** Элементы отсортированы по алфавиту (независимо от регистра).

---

## Сценарии проверки валидации

### Сценарий 6: Создание элемента с пустым именем

**Описание:** Проверка валидации - имя не должно быть пустым.

**Команда PowerShell:**
```powershell
try {
    Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
        -Method Post `
        -ContentType "application/json" `
        -Body '{"name": "", "price": 100.00}'
} catch {
    $_.Exception.Response.StatusCode.value__
    $_.ErrorDetails.Message | ConvertFrom-Json
}
```

**Ожидаемый результат:**
- Статус: `400 Bad Request`
- Тело ответа:
```json
{
  "code": "validation",
  "message": "Поле name не должно быть пустым",
  "requestId": "уникальный ID"
}
```

**Проверка:** Валидация работает, ошибка возвращается в едином формате.

---

### Сценарий 7: Создание элемента с именем из пробелов

**Описание:** Проверка, что имя из пробелов считается пустым.

**Команда PowerShell:**
```powershell
try {
    Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
        -Method Post `
        -ContentType "application/json" `
        -Body '{"name": "   ", "price": 100.00}'
} catch {
    $_.Exception.Response.StatusCode.value__
    $_.ErrorDetails.Message | ConvertFrom-Json
}
```

**Ожидаемый результат:**
- Статус: `400 Bad Request`
- Сообщение об ошибке валидации

**Проверка:** Строка из пробелов корректно обрабатывается как пустая.

---

### Сценарий 8: Создание элемента с отрицательной ценой

**Описание:** Проверка валидации - цена не может быть отрицательной.

**Команда PowerShell:**
```powershell
try {
    Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
        -Method Post `
        -ContentType "application/json" `
        -Body '{"name": "Товар", "price": -100.00}'
} catch {
    $_.Exception.Response.StatusCode.value__
    $_.ErrorDetails.Message | ConvertFrom-Json
}
```

**Ожидаемый результат:**
- Статус: `400 Bad Request`
- Тело ответа:
```json
{
  "code": "validation",
  "message": "Поле price не может быть отрицательным",
  "requestId": "уникальный ID"
}
```

**Проверка:** Правило валидации цены работает корректно.

---

### Сценарий 9: Создание элемента с нулевой ценой

**Описание:** Проверка, что нулевая цена допустима.

**Команда PowerShell:**
```powershell
$response = Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
    -Method Post `
    -ContentType "application/json" `
    -Body '{"name": "Бесплатный товар", "price": 0}'

$response
```

**Ожидаемый результат:**
- Статус: `201 Created`
- Элемент создан с ценой 0

**Проверка:** Нулевая цена разрешена (только отрицательные запрещены).

---

### Сценарий 10: Запрос несуществующего элемента

**Описание:** Проверка обработки ошибки "не найден".

**Команда PowerShell:**
```powershell
$fakeId = [Guid]::NewGuid()

try {
    Invoke-RestMethod -Uri "http://localhost:5000/api/items/$fakeId" -Method Get
} catch {
    $_.Exception.Response.StatusCode.value__
    $_.ErrorDetails.Message | ConvertFrom-Json
}
```

**Ожидаемый результат:**
- Статус: `404 Not Found`
- Тело ответа:
```json
{
  "code": "not_found",
  "message": "Элемент не найден",
  "requestId": "уникальный ID"
}
```

**Проверка:** Ошибка 404 возвращается в едином формате с requestId.

---

## Проверка работы middleware

### Сценарий 11: Проверка заголовка X-Request-Id

**Описание:** Middleware должен добавлять уникальный идентификатор запроса в ответ.

**Команда PowerShell:**
```powershell
$response = Invoke-WebRequest -Uri "http://localhost:5000/api/items" -Method Get

# Проверяем наличие заголовка
$response.Headers["X-Request-Id"]
```

**Ожидаемый результат:**
- Заголовок `X-Request-Id` присутствует
- Значение - строка (UUID или custom ID)

**Проверка:** Каждый ответ содержит уникальный идентификатор запроса.

---

### Сценарий 12: Использование собственного Request-Id

**Описание:** Клиент может передать свой Request-Id, и он будет использован.

**Команда PowerShell:**
```powershell
$myRequestId = "test-request-12345"

$response = Invoke-WebRequest -Uri "http://localhost:5000/api/items" `
    -Method Get `
    -Headers @{"X-Request-Id" = $myRequestId}

$response.Headers["X-Request-Id"]
```

**Ожидаемый результат:**
- Возвращаемый `X-Request-Id` совпадает с переданным
- Значение: `test-request-12345`

**Проверка:** Middleware использует клиентский Request-Id если он валиден.

---

### Сценарий 13: Проверка времени выполнения в логах

**Описание:** Каждый запрос должен логироваться с временем выполнения.

**Действия:**
1. Выполните любой запрос (например, GET /api/items)
2. Проверьте консоль приложения

**Ожидаемый вывод в консоли:**
```
info: Pr1.MinWebService.Middlewares.TimingAndLogMiddleware[0]
      Запрос обработан. requestId=abc123 method=GET path=/api/items status=200 timeMs=3
```

**Проверка:**
- В логе присутствует requestId
- Указан HTTP метод и путь
- Указан статус ответа
- Указано время выполнения в миллисекундах

---

## Комплексный сценарий: Полный цикл работы

### Сценарий 14: Создание, получение и проверка ошибок

**Команда PowerShell (полный скрипт):**
```powershell
# Шаг 1: Очистка (перезапустите приложение для чистого состояния)

# Шаг 2: Проверяем пустой список
Write-Host "=== Шаг 1: Проверка пустого списка ===" -ForegroundColor Cyan
$list = Invoke-RestMethod -Uri "http://localhost:5000/api/items" -Method Get
Write-Host "Количество элементов: $($list.Count)" -ForegroundColor Green

# Шаг 3: Создаем валидный элемент
Write-Host "`n=== Шаг 2: Создание элемента ===" -ForegroundColor Cyan
$newItem = Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
    -Method Post `
    -ContentType "application/json" `
    -Body '{"name": "Тестовый товар", "price": 1999.99}'
Write-Host "Создан элемент с ID: $($newItem.id)" -ForegroundColor Green

# Шаг 4: Получаем элемент по ID
Write-Host "`n=== Шаг 3: Получение по ID ===" -ForegroundColor Cyan
$retrieved = Invoke-RestMethod -Uri "http://localhost:5000/api/items/$($newItem.id)" -Method Get
Write-Host "Получен элемент: $($retrieved.name) - $($retrieved.price) руб." -ForegroundColor Green

# Шаг 5: Проверяем список
Write-Host "`n=== Шаг 4: Проверка списка ===" -ForegroundColor Cyan
$list = Invoke-RestMethod -Uri "http://localhost:5000/api/items" -Method Get
Write-Host "Количество элементов: $($list.Count)" -ForegroundColor Green

# Шаг 6: Пытаемся создать невалидный элемент (пустое имя)
Write-Host "`n=== Шаг 5: Проверка валидации (пустое имя) ===" -ForegroundColor Cyan
try {
    Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
        -Method Post `
        -ContentType "application/json" `
        -Body '{"name": "", "price": 100}'
    Write-Host "ОШИБКА: Валидация не сработала!" -ForegroundColor Red
} catch {
    $error = $_.ErrorDetails.Message | ConvertFrom-Json
    Write-Host "Валидация сработала: $($error.message)" -ForegroundColor Green
    Write-Host "RequestId: $($error.requestId)" -ForegroundColor Yellow
}

# Шаг 7: Пытаемся создать невалидный элемент (отрицательная цена)
Write-Host "`n=== Шаг 6: Проверка валидации (отрицательная цена) ===" -ForegroundColor Cyan
try {
    Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
        -Method Post `
        -ContentType "application/json" `
        -Body '{"name": "Товар", "price": -50}'
    Write-Host "ОШИБКА: Валидация не сработала!" -ForegroundColor Red
} catch {
    $error = $_.ErrorDetails.Message | ConvertFrom-Json
    Write-Host "Валидация сработала: $($error.message)" -ForegroundColor Green
    Write-Host "RequestId: $($error.requestId)" -ForegroundColor Yellow
}

# Шаг 8: Пытаемся получить несуществующий элемент
Write-Host "`n=== Шаг 7: Запрос несуществующего элемента ===" -ForegroundColor Cyan
try {
    $fakeId = [Guid]::NewGuid()
    Invoke-RestMethod -Uri "http://localhost:5000/api/items/$fakeId" -Method Get
    Write-Host "ОШИБКА: Элемент найден, хотя не должен существовать!" -ForegroundColor Red
} catch {
    $error = $_.ErrorDetails.Message | ConvertFrom-Json
    Write-Host "Ошибка 404: $($error.message)" -ForegroundColor Green
    Write-Host "RequestId: $($error.requestId)" -ForegroundColor Yellow
}

Write-Host "`n=== Все тесты завершены ===" -ForegroundColor Cyan
```

**Ожидаемый результат:**
Все шаги выполняются успешно, валидация работает, ошибки возвращаются в едином формате.

---

## Анализ логов

После выполнения всех сценариев проверьте консоль приложения. Должны быть записи вида:

```
info: Pr1.MinWebService.Middlewares.TimingAndLogMiddleware[0]
      Запрос обработан. requestId=a1b2c3d4 method=GET path=/api/items status=200 timeMs=5

warn: Pr1.MinWebService.Middlewares.ErrorHandlingMiddleware[0]
      Ошибка предметной области. requestId=e5f6g7h8
      Pr1.MinWebService.Errors.ValidationException: Поле name не должно быть пустым

info: Pr1.MinWebService.Middlewares.TimingAndLogMiddleware[0]
      Запрос обработан. requestId=e5f6g7h8 method=POST path=/api/items status=400 timeMs=2
```

### Проверка структуры логов

Каждая запись должна содержать:
- ✅ Уникальный `requestId`
- ✅ HTTP метод (`GET`, `POST`)
- ✅ Путь запроса (`/api/items`)
- ✅ Статус ответа (`200`, `400`, `404`)
- ✅ Время выполнения в миллисекундах

---

## Итоговая проверка требований

| Требование | Реализовано | Сценарий |
|-----------|-------------|----------|
| GET /api/items возвращает список | ✅ | 1, 4, 5 |
| GET /api/items/{id} возвращает элемент | ✅ | 3 |
| GET /api/items/{id} возвращает 404 для несуществующего | ✅ | 10 |
| POST /api/items создает элемент | ✅ | 2, 5 |
| POST /api/items валидирует имя | ✅ | 6, 7 |
| POST /api/items валидирует цену | ✅ | 8, 9 |
| Единый формат ошибок с requestId | ✅ | 6, 8, 10 |
| Логирование с requestId и временем | ✅ | 13 |
| In-Memory хранилище | ✅ | - |
| Потокобезопасность (ConcurrentDictionary) | ✅ | - |

---

## Дополнительные проверки (опционально)

### Проверка производительности

```powershell
# Измерение времени создания 100 элементов
$sw = [System.Diagnostics.Stopwatch]::StartNew()

1..100 | ForEach-Object {
    Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
        -Method Post `
        -ContentType "application/json" `
        -Body "{`"name`": `"Товар $_`", `"price`": $($_*10)}"
}

$sw.Stop()
Write-Host "Создано 100 элементов за $($sw.ElapsedMilliseconds) мс"

# Проверяем, что все элементы в списке
$all = Invoke-RestMethod -Uri "http://localhost:5000/api/items"
Write-Host "Всего элементов в базе: $($all.Count)"
```

### Проверка параллельных запросов

```powershell
# Параллельное создание элементов
$jobs = 1..10 | ForEach-Object {
    Start-Job -ScriptBlock {
        param($index)
        Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
            -Method Post `
            -ContentType "application/json" `
            -Body "{`"name`": `"Параллельный $_`", `"price`": 100}"
    } -ArgumentList $_
}

$jobs | Wait-Job | Receive-Job
$jobs | Remove-Job

# Проверяем количество созданных элементов
$all = Invoke-RestMethod -Uri "http://localhost:5000/api/items"
Write-Host "Создано параллельно: $($all.Count) элементов"
```

---

## Выводы

После прохождения всех сценариев можно сделать следующие выводы:

1. **Функциональность**: Все три endpoint работают корректно
2. **Валидация**: Правила предметной области применяются и возвращают понятные ошибки
3. **Согласованность**: Все ошибки возвращаются в едином формате ErrorResponse
4. **Трассируемость**: Каждый запрос имеет requestId в ответе и в логах
5. **Производительность**: Время выполнения логируется для каждого запроса
6. **Потокобезопасность**: ConcurrentDictionary защищает от конфликтов при параллельных запросах

Все требования практического занятия выполнены.
