# Практическое занятие №1: Мини веб-служба

## Описание проекта

Веб-служба для управления каталогом элементов (Items) с хранением данных в памяти процесса. Реализован конвейер обработки запросов с middleware для логирования, обработки ошибок и измерения времени выполнения.

## Предметная область

**Каталог товаров** - простая система для управления элементами с именем и ценой. 

### Правила валидации
- Имя элемента не должно быть пустым
- Цена не может быть отрицательной

## Технологии

- .NET 8.0
- ASP.NET Core Minimal API
- In-Memory хранилище (ConcurrentDictionary)

## Требования для запуска

- **.NET 8.0 SDK или выше** - ОБЯЗАТЕЛЬНО!
  - Скачать: https://dotnet.microsoft.com/download/dotnet/8.0
  - Выберите "SDK" (не Runtime!)
  - После установки перезапустите терминал

### Проверка установки .NET SDK

Перед началом работы убедитесь, что .NET SDK установлен:

```powershell
dotnet --version
```

Должна отобразиться версия 8.0.xxx или выше. Если команда не найдена:

1. Скачайте .NET 8.0 SDK: https://dotnet.microsoft.com/download/dotnet/8.0
2. Установите SDK (не Runtime!)
3. Перезапустите PowerShell/терминал
4. Проверьте снова: `dotnet --version`

## Установка и запуск

### 1. Клонирование репозитория
```bash
git clone <repository-url>
cd task1_framework
```

### 2. Восстановление зависимостей
```bash
dotnet restore
```

### 3. Сборка проекта
```bash
dotnet build
```

### 4. Запуск приложения
```bash
dotnet run --urls http://localhost:5000
```

По умолчанию приложение запускается на:
- HTTP: `http://localhost:5000`
- HTTPS: `https://localhost:5001`

## API Endpoints

### 1. Получить список всех элементов
```http
GET /api/items
```

**Пример ответа (200 OK):**
```json
[
  {
    "id": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
    "name": "Товар 1",
    "price": 100.50
  }
]
```

### 2. Получить элемент по ID
```http
GET /api/items/{id}
```

**Пример успешного ответа (200 OK):**
```json
{
  "id": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
  "name": "Товар 1",
  "price": 100.50
}
```

**Пример ответа при отсутствии элемента (404 Not Found):**
```json
{
  "code": "not_found",
  "message": "Элемент не найден",
  "requestId": "a1b2c3d4e5f6"
}
```

### 3. Создать новый элемент
```http
POST /api/items
Content-Type: application/json

{
  "name": "Новый товар",
  "price": 250.00
}
```

**Пример успешного ответа (201 Created):**
```json
{
  "id": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
  "name": "Новый товар",
  "price": 250.00
}
```

**Заголовок Location:** `/api/items/3fa85f64-5717-4562-b3fc-2c963f66afa6`

**Пример ответа при ошибке валидации (400 Bad Request):**
```json
{
  "code": "validation",
  "message": "Поле name не должно быть пустым",
  "requestId": "a1b2c3d4e5f6"
}
```

## Архитектура конвейера обработки

Запрос проходит через следующие middleware (в порядке выполнения):

1. **RequestIdMiddleware** - генерирует уникальный идентификатор запроса
2. **ErrorHandlingMiddleware** - перехватывает исключения и формирует единый формат ошибок
3. **TimingAndLogMiddleware** - измеряет время выполнения и записывает данные в журнал

### Формат логов

```
info: Pr1.MinWebService.Middlewares.TimingAndLogMiddleware[0]
      Запрос обработан. requestId=a1b2c3d4e5f6 method=GET path=/api/items status=200 timeMs=5
```

## Тестирование

### Использование PowerShell (Windows)

См. файл `TEST_SCENARIOS.md` для подробных сценариев тестирования.

**Быстрая проверка:**
```powershell
# Создать элемент
$response = Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
    -Method Post `
    -ContentType "application/json" `
    -Body '{"name": "Тестовый товар", "price": 99.99}'
$id = $response.id

# Получить созданный элемент
Invoke-RestMethod -Uri "http://localhost:5000/api/items/$id"

# Получить список всех элементов
Invoke-RestMethod -Uri "http://localhost:5000/api/items"
```

### Использование curl

```bash
# Создать элемент
curl -X POST http://localhost:5000/api/items \
  -H "Content-Type: application/json" \
  -d '{"name": "Тестовый товар", "price": 99.99}'

# Получить список
curl http://localhost:5000/api/items

# Получить по ID
curl http://localhost:5000/api/items/{id}

# Проверка валидации (пустое имя)
curl -X POST http://localhost:5000/api/items \
  -H "Content-Type: application/json" \
  -d '{"name": "", "price": 99.99}'

# Проверка валидации (отрицательная цена)
curl -X POST http://localhost:5000/api/items \
  -H "Content-Type: application/json" \
  -d '{"name": "Товар", "price": -10}'
```

## Структура проекта

```
├── Domain/                      # Модели предметной области
│   ├── Item.cs                  # Основная сущность
│   ├── CreateItemRequest.cs     # DTO для создания
│   └── ErrorResponse.cs         # Единый формат ошибок
├── Errors/                      # Исключения
│   ├── DomainException.cs       # Базовое исключение
│   ├── NotFoundException.cs     # Элемент не найден
│   └── ValidationException.cs   # Ошибка валидации
├── Middlewares/                 # Конвейер обработки
│   ├── RequestIdMiddleware.cs   # Генерация ID запроса
│   ├── ErrorHandlingMiddleware.cs # Обработка ошибок
│   └── TimingAndLogMiddleware.cs  # Логирование и время
├── Services/                    # Бизнес-логика
│   ├── IItemRepository.cs       # Интерфейс репозитория
│   ├── InMemoryItemRepository.cs # Реализация в памяти
│   └── RequestId.cs             # Утилита для ID запросов
└── Program.cs                   # Точка входа и конфигурация
```

## Безопасность и эксплуатационные аспекты

### Реализовано

1. **Потокобезопасность**: Используется `ConcurrentDictionary` для защиты от конфликтов при параллельных запросах
2. **Валидация входных данных**: Проверка на пустые значения и недопустимые данные
3. **Единый формат ошибок**: Все ошибки возвращаются в согласованном виде с requestId для трассировки
4. **Трассировка запросов**: Каждый запрос имеет уникальный идентификатор для поиска в логах
5. **Измерение производительности**: Автоматическое логирование времени выполнения каждого запроса

### Ограничения текущей реализации

1. Данные хранятся в памяти процесса и теряются при перезапуске
2. Нет ограничения на размер входных данных
3. Нет пагинации для списка элементов
4. Отсутствует аутентификация и авторизация
5. Нет rate limiting для защиты от перегрузки

## Авторы

Практическое занятие по дисциплине "Разработка веб-служб"

## Лицензия

Учебный проект
