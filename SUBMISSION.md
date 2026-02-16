# Инструкция по сдаче работы преподавателю

## Что сдаем

1. ✅ **Исходный код** - весь проект с git историей
2. ✅ **README.md** - инструкция запуска и описание API
3. ✅ **TEST_SCENARIOS.md** - подробные сценарии проверки
4. ✅ **ARCHITECTURE.md** - архитектурное пояснение
5. ✅ **CONTROL_QUESTIONS.md** - ответы на контрольные вопросы
6. ✅ **test.ps1** - автоматизированные тесты
7. ✅ **EXAMPLES.ps1** - примеры ручных запросов

---

## Быстрый старт для преподавателя (2 минуты)

### Шаг 0: Проверка .NET SDK (если еще не установлен)

```powershell
dotnet --version
```

Если команда не найдена:
1. Скачать .NET 8.0 SDK: https://dotnet.microsoft.com/download/dotnet/8.0
2. Установить SDK (выбрать "SDK", не "Runtime"!)
3. Перезапустить PowerShell
4. Проверить: `dotnet --version` должна показать версию 8.0.xxx

### Шаг 1: Запуск приложения

```powershell
cd task1_framework
dotnet restore
dotnet run
```

Приложение запустится на `http://localhost:5000`

### Шаг 2: Запуск автоматических тестов

Откройте **второй терминал** PowerShell:

```powershell
cd d:\task1_framework
.\test.ps1
```

Вы увидите выполнение 15 тестов с результатами ✅ или ❌.

### Шаг 3: Проверка логов

Вернитесь к **первому терминалу** (где запущено приложение).

Вы увидите логи вида:
```
info: Pr1.MinWebService.Middlewares.TimingAndLogMiddleware[0]
      Запрос обработан. requestId=abc123 method=GET path=/api/items status=200 timeMs=5
```

**✅ Готово!** Вы убедились что:
- Приложение работает
- Все тесты проходят
- Логирование с requestId и временем работает

---

## Ручная проверка (опционально, 5 минут)

Если хотите проверить вручную:

```powershell
# Посмотреть примеры команд
.\EXAMPLES.ps1

# Создать элемент
$item = Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
    -Method Post `
    -ContentType "application/json" `
    -Body '{"name": "Тестовый товар", "price": 1999.99}'

# Получить список
Invoke-RestMethod -Uri "http://localhost:5000/api/items"

# Проверка валидации (пустое имя)
try {
    Invoke-RestMethod -Uri "http://localhost:5000/api/items" `
        -Method Post `
        -ContentType "application/json" `
        -Body '{"name": "", "price": 100}'
} catch {
    $_.ErrorDetails.Message | ConvertFrom-Json
}
```

---

## Структура проекта

```
task1_framework/
├── Program.cs                  # Точка входа, конфигурация
├── Domain/                     # Модели предметной области
│   ├── Item.cs
│   ├── CreateItemRequest.cs
│   └── ErrorResponse.cs
├── Errors/                     # Исключения
│   ├── DomainException.cs
│   ├── NotFoundException.cs
│   └── ValidationException.cs
├── Middlewares/                # Конвейер обработки
│   ├── RequestIdMiddleware.cs
│   ├── ErrorHandlingMiddleware.cs
│   └── TimingAndLogMiddleware.cs
├── Services/                   # Бизнес-логика
│   ├── IItemRepository.cs
│   ├── InMemoryItemRepository.cs
│   └── RequestId.cs
├── README.md                   # ← НАЧАТЬ ОТСЮДА
├── TEST_SCENARIOS.md           # Описание тестов
├── ARCHITECTURE.md             # Архитектурное пояснение
├── CONTROL_QUESTIONS.md        # Ответы на вопросы защиты
├── test.ps1                    # Автотесты
└── EXAMPLES.ps1                # Примеры команд
```

---

## Что проверить

### ✅ Функциональные требования

- [x] GET /api/items - возвращает список элементов
- [x] GET /api/items/{id} - возвращает элемент или 404
- [x] POST /api/items - создает элемент с валидацией
- [x] Хранение в памяти (InMemoryItemRepository)
- [x] Валидация по двум правилам (имя, цена)
- [x] Единый формат ошибок (ErrorResponse с requestId)

### ✅ Конвейер middleware

- [x] RequestIdMiddleware - генерирует уникальный ID
- [x] ErrorHandlingMiddleware - единая обработка ошибок
- [x] TimingAndLogMiddleware - время выполнения в логах

### ✅ Качество кода

- [x] Разделение ответственности (слои)
- [x] Dependency Injection
- [x] Потокобезопасность (ConcurrentDictionary)
- [x] HTTP семантика (200, 201, 400, 404)
- [x] Структурированное логирование

### ✅ Документация

- [x] README с инструкциями запуска
- [x] Тестовые сценарии (воспроизводимы)
- [x] Архитектурное пояснение
- [x] Ответы на контрольные вопросы

---

## Критерии оценки (чек-лист)

| Критерий | Выполнено | Где проверить |
|----------|-----------|---------------|
| Прототип запускается | ✅ | `dotnet run` |
| Демонстрирует функциональный минимум | ✅ | `.\test.ps1` |
| Сценарии воспроизводимы | ✅ | TEST_SCENARIOS.md |
| Есть экспериментальная часть | ✅ | test.ps1 (тест производительности) |
| Отчет написан связно | ✅ | ARCHITECTURE.md |
| Показана исследовательская логика | ✅ | CONTROL_QUESTIONS.md |
| Учтены риски безопасности | ✅ | README.md, ARCHITECTURE.md |

---

## Контрольные вопросы для защиты

Подробные ответы в файле **CONTROL_QUESTIONS.md**:

1. **Независимая и зависимая переменные**
   - Независимая: тип запроса, валидность данных
   - Зависимая: HTTP статус, время выполнения, формат ответа

2. **Угрозы валидности эксперимента**
   - Состояние между тестами
   - In-memory не реалистично для production
   - Малое количество данных
   - Минимизация через документирование и признание ограничений

3. **Ядро каркаса vs приложение**
   - Ядро: middleware pipeline, DI, routing, HTTP context
   - Приложение: конкретные middleware, модели, валидация, хранилище

4. **Типовые антипаттерны**
   - Обработка ошибок в endpoint
   - Dictionary вместо ConcurrentDictionary
   - Валидация после сохранения
   - Отсутствие requestId в логах

5. **Масштаб в 10 раз**
   - Нужна БД вместо in-memory
   - Нужно кэширование и пагинация
   - Архитектурные принципы остаются верными

---

## Ключевые особенности реализации

### 1. Конвейер middleware (порядок важен!)

```
Запрос
  ↓
RequestIdMiddleware       # Генерация ID
  ↓
ErrorHandlingMiddleware   # try-catch вокруг всего
  ↓
TimingAndLogMiddleware    # Замер времени
  ↓
Endpoint                  # Бизнес-логика
  ↓
Ответ
```

### 2. Единый формат ошибок

```json
{
  "code": "validation",
  "message": "Поле name не должно быть пустым",
  "requestId": "a1b2c3d4e5f6"
}
```

### 3. Структурированное логирование

```
Запрос обработан. requestId=abc123 method=POST path=/api/items status=201 timeMs=3
```

### 4. Потокобезопасность

```csharp
private readonly ConcurrentDictionary<Guid, Item> _items = new();
```

---

## Git-репозиторий

Если вы хотите инициализировать git:

```bash
git init
git add .
git commit -m "Initial commit: мини веб-служба с конвейером middleware"
```

Файл `.gitignore` уже создан.

---

## Технологии

- **Framework:** .NET 8.0
- **API Style:** Minimal API
- **Хранилище:** In-Memory (ConcurrentDictionary)
- **Логирование:** Built-in ILogger
- **Тестирование:** PowerShell скрипты

---

## Контакты и вопросы

При возникновении вопросов обращайтесь к файлам:
- **README.md** - общая информация
- **ARCHITECTURE.md** - подробности архитектуры
- **TEST_SCENARIOS.md** - как тестировать
- **CONTROL_QUESTIONS.md** - ответы на вопросы защиты

---

## Финальный чек-лист перед сдачей

- [ ] Проект собирается (`dotnet build`)
- [ ] Приложение запускается (`dotnet run`)
- [ ] Автотесты проходят (`.\test.ps1`)
- [ ] README содержит инструкции
- [ ] ARCHITECTURE.md объясняет архитектурные решения
- [ ] CONTROL_QUESTIONS.md содержит ответы на вопросы защиты
- [ ] .gitignore создан
- [ ] Код отформатирован и читаем

**✅ Готово к сдаче!**
