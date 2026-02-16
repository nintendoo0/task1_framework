# Ответы на контрольные вопросы

## Вопрос 1: Что в Вашей работе выступает независимой переменной и что выступает зависимой переменной?

### Независимые переменные (то, что мы изменяем):

1. **Тип HTTP запроса** (GET, POST)
   - Мы решаем, какой endpoint вызвать
   - Это влияет на маршрутизацию и обработку

2. **Входные данные запроса**
   - Валидные данные: `{"name": "Товар", "price": 100}`
   - Невалидные данные: `{"name": "", "price": -50}`
   - Это влияет на путь выполнения (успех или ошибка валидации)

3. **Наличие/отсутствие элемента** (для GET по ID)
   - Существующий ID → успешный ответ
   - Несуществующий ID → ошибка 404

4. **Кастомный Request-Id** (передается или генерируется)
   - Клиент передает свой ID
   - Система генерирует новый

### Зависимые переменные (то, что мы измеряем):

1. **HTTP статус ответа**
   - 200 OK (успешное чтение)
   - 201 Created (успешное создание)
   - 400 Bad Request (ошибка валидации)
   - 404 Not Found (элемент не найден)
   - 500 Internal Server Error (непредвиденная ошибка)

2. **Время выполнения запроса** (в миллисекундах)
   - Измеряется в `TimingAndLogMiddleware`
   - Логируется для каждого запроса
   - Зависит от сложности операции

3. **Формат ответа**
   - При успехе: объект Item или массив Item[]
   - При ошибке: объект ErrorResponse с полями code, message, requestId

4. **Наличие requestId в ответе и логах**
   - Заголовок `X-Request-Id` в HTTP ответе
   - Поле `requestId` в теле ответа об ошибке
   - Запись в логе с тем же requestId

### Связь между переменными:

```
Независимая переменная        →  Зависимая переменная
─────────────────────────────────────────────────────────
POST с валидными данными      →  201 Created, Item в ответе
POST с пустым именем          →  400 Bad Request, ErrorResponse
POST с отрицательной ценой    →  400 Bad Request, ErrorResponse
GET существующего ID          →  200 OK, Item в ответе
GET несуществующего ID        →  404 Not Found, ErrorResponse
GET /api/items                →  200 OK, массив Items
```

---

## Вопрос 2: Какие угрозы валидности у Вашего эксперимента и как Вы пытались их уменьшить?

### Внутренняя валидность (корректность эксперимента)

#### Угроза 1: Состояние между тестами
**Проблема:** Данные в памяти не очищаются между тестами, что может повлиять на результаты последующих тестов.

**Минимизация:**
- Документирование необходимости перезапуска приложения для чистого состояния
- Тесты написаны так, чтобы не зависеть от порядка выполнения
- В автоматическом скрипте `test.ps1` тесты учитывают накопленное состояние

#### Угроза 2: Параллельные запросы
**Проблема:** При параллельном выполнении тестов возможны race conditions.

**Минимизация:**
- Использование `ConcurrentDictionary` для потокобезопасности
- Тесты выполняются последовательно в скрипте
- Отдельный тест производительности для проверки параллельной работы

#### Угроза 3: Зависимость от времени
**Проблема:** Измерения времени выполнения могут варьироваться от запуска к запуску.

**Минимизация:**
- Измеряем время, но не устанавливаем жесткие границы
- Учитываем, что первые запросы могут быть медленнее (прогрев JIT)
- В тесте производительности создаем 50 элементов для усреднения

### Внешняя валидность (применимость к реальным условиям)

#### Угроза 4: In-memory хранилище не реалистично
**Проблема:** В реальных условиях используется БД, а не память процесса.

**Признание ограничения:**
- В `ARCHITECTURE.md` четко описаны границы применимости
- Объяснено, что при масштабировании нужна БД
- Интерфейс `IItemRepository` позволяет заменить реализацию

#### Угроза 5: Малое количество данных
**Проблема:** Тестирование на 50-100 элементах не показывает проблемы больших данных.

**Минимизация:**
- Тест производительности создает 50 элементов для базовой проверки
- Документировано, что при 100,000+ элементах нужна БД
- Можно легко увеличить количество элементов в тестах

#### Угроза 6: Отсутствие реальной нагрузки
**Проблема:** Тесты выполняются последовательно, а не с высокой параллельностью.

**Минимизация:**
- `ConcurrentDictionary` обеспечивает потокобезопасность
- В `TEST_SCENARIOS.md` есть пример проверки параллельных запросов
- Для реальной нагрузки можно использовать k6, Apache Bench, или JMeter

### Конструктная валидность (измеряем ли мы то, что хотим)

#### Угроза 7: Время выполнения включает сетевые задержки
**Проблема:** `TimingAndLogMiddleware` измеряет не только обработку, но и сетевой I/O.

**Признание ограничения:**
- Это ожидаемое поведение - измеряем время от получения запроса до отправки ответа
- Для более детального анализа можно добавить отдельные метрики для разных частей

#### Угроза 8: Единый формат ошибок проверяется вручную
**Проблема:** Нет автоматической проверки, что ВСЕ ошибки возвращаются в едином формате.

**Минимизация:**
- Централизованный `ErrorHandlingMiddleware` гарантирует единообразие
- Тесты проверяют ErrorResponse для разных типов ошибок (валидация, 404)
- Можно добавить юнит-тесты для middleware

### Статистическая валидность

#### Угроза 9: Единичные измерения
**Проблема:** Каждый сценарий выполняется один раз, нет усреднения.

**Минимизация:**
- Для времени выполнения: тест создает 50 элементов и усредняет
- Для функциональности: проверяем разные варианты входных данных
- В реальном проекте можно добавить benchmark tests

---

## Вопрос 3: Какая часть решения должна быть в ядре каркаса, а какая должна оставаться на стороне приложения?

### Ядро каркаса (ASP.NET Core Framework)

Это функциональность, которая нужна ЛЮБОМУ веб-приложению:

#### 1. Конвейер middleware
```csharp
// Инфраструктура для построения конвейера
public interface IMiddleware
{
    Task InvokeAsync(HttpContext context, RequestDelegate next);
}
```

**Почему в ядре:**
- Универсальный паттерн Chain of Responsibility
- Нужен всем приложениям (логирование, обработка ошибок, аутентификация)
- Порядок выполнения критичен для корректной работы

#### 2. Dependency Injection контейнер
```csharp
services.AddSingleton<IItemRepository, InMemoryItemRepository>();
```

**Почему в ядре:**
- Универсальный паттерн управления зависимостями
- Нужен для всех приложений
- Время жизни объектов (Singleton, Scoped, Transient) универсально

#### 3. Маршрутизация и HTTP контекст
```csharp
app.MapGet("/api/items", handler);
```

**Почему в ядре:**
- Базовая функциональность HTTP сервера
- Routing table, параметры маршрута, query string - универсальны
- HttpContext - стандартизированное представление запроса/ответа

#### 4. Сериализация JSON
```csharp
options.SerializerOptions.DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull;
```

**Почему в ядре:**
- Стандартный формат для REST API
- Конфигурация сериализатора универсальна

### Приложение (наш код)

Это бизнес-специфичная логика:

#### 1. Middleware для конкретных задач
```csharp
public class RequestIdMiddleware { }
public class ErrorHandlingMiddleware { }
public class TimingAndLogMiddleware { }
```

**Почему в приложении:**
- Каждое приложение решает, какие middleware нужны
- Формат requestId может различаться
- Формат логов специфичен для проекта

**НО:** Можно вынести в библиотеку для переиспользования в других проектах.

#### 2. Модели предметной области
```csharp
public record Item(Guid Id, string Name, decimal Price);
```

**Почему в приложении:**
- Полностью специфично для бизнеса
- У каждого приложения свои сущности

#### 3. Правила валидации
```csharp
if (string.IsNullOrWhiteSpace(request.Name))
    throw new ValidationException("Поле name не должно быть пустым");
```

**Почему в приложении:**
- Специфичные бизнес-правила
- У каждого домена свои ограничения

**НО:** Механизм валидации (например, FluentValidation) может быть в библиотеке.

#### 4. Хранилище данных
```csharp
public class InMemoryItemRepository : IItemRepository { }
```

**Почему в приложении:**
- Специфичная реализация для конкретного приложения
- Каждое приложение выбирает свое хранилище (in-memory, SQL, Redis)

**НО:** Интерфейс `IItemRepository` - паттерн Repository может быть в библиотеке.

### Граница между каркасом и приложением

#### Что можно вынести в переиспользуемую библиотеку:

1. **Базовый ErrorHandlingMiddleware**
   - Принимает `Func<Exception, (int statusCode, object response)>`
   - Приложение настраивает, как обрабатывать конкретные исключения

2. **Базовый TimingMiddleware**
   - Приложение настраивает, куда писать метрики (консоль, Prometheus, etc.)

3. **Интерфейсы и базовые классы**
   - `DomainException` с кодом и статусом - универсален
   - Приложение наследует конкретные исключения

#### Пример правильного разделения:

```
┌─────────────────────────────────────────┐
│   ASP.NET Core (Microsoft)              │
│   - Middleware pipeline                 │
│   - DI container                        │
│   - Routing, HTTP context               │
└─────────────────────────────────────────┘
                 ↓
┌─────────────────────────────────────────┐
│   Переиспользуемая библиотека (наша)    │
│   - BaseErrorHandlingMiddleware         │
│   - BaseTimingMiddleware                │
│   - DomainException (базовый)           │
│   - IRepository<T> (паттерн)            │
└─────────────────────────────────────────┘
                 ↓
┌─────────────────────────────────────────┐
│   Конкретное приложение                 │
│   - RequestIdMiddleware                 │
│   - Item, CreateItemRequest             │
│   - ValidationException, NotFoundException│
│   - InMemoryItemRepository              │
│   - Endpoints                           │
└─────────────────────────────────────────┘
```

---

## Вопрос 4: Какие типовые ошибки или антипаттерны Вы обнаружили в процессе реализации?

### 1. ❌ Обработка ошибок в каждом endpoint (God Endpoint)

**Изначальный подход:**
```csharp
app.MapPost("/api/items", (request) => 
{
    try {
        if (string.IsNullOrWhiteSpace(request.Name))
            return Results.BadRequest(new { error = "Invalid name" });
        // ...
    } catch (Exception ex) {
        return Results.Problem(ex.Message);
    }
});
```

**Проблемы:**
- Дублирование кода обработки ошибок
- Разные форматы ошибок в разных endpoints
- Забываем добавить requestId
- Смешивание бизнес-логики и инфраструктуры

**Решение:**
Централизованный `ErrorHandlingMiddleware` с единым форматом `ErrorResponse`.

---

### 2. ❌ Валидация после сохранения данных

**Антипаттерн:**
```csharp
var item = repo.Create(request.Name, request.Price); // Сохранили
if (item.Price < 0) // Проверили
    throw new ValidationException("Invalid price");
```

**Проблемы:**
- Данные уже в хранилище
- Откат транзакции сложен
- Нарушение принципа "fail fast"

**Решение:**
Валидация ДО вызова `repo.Create()`.

---

### 3. ❌ Использование обычного Dictionary в многопоточной среде

**Антипаттерн:**
```csharp
private readonly Dictionary<Guid, Item> _items = new();

public Item Create(string name, decimal price)
{
    var item = new Item(Guid.NewGuid(), name, price);
    _items[item.Id] = item; // Race condition!
    return item;
}
```

**Проблемы:**
- Dictionary не потокобезопасен
- При параллельных запросах возможна порча данных или исключение
- Трудно воспроизвести в тестах (недетерминированно)

**Решение:**
`ConcurrentDictionary<Guid, Item>` с потокобезопасными операциями.

---

### 4. ❌ Middleware не вызывает _next

**Антипаттерн:**
```csharp
public async Task Invoke(HttpContext context)
{
    var requestId = GenerateId();
    context.Items["requestId"] = requestId;
    // Забыли: await _next(context);
}
```

**Проблемы:**
- Конвейер прерывается
- Endpoints не выполняются
- Клиент получает пустой ответ

**Решение:**
Всегда вызывать `await _next(context)` (если это не терминальный middleware).

---

### 5. ❌ Неправильный порядок middleware

**Антипаттерн:**
```csharp
app.UseMiddleware<ErrorHandlingMiddleware>();
app.UseMiddleware<RequestIdMiddleware>();
```

**Проблемы:**
- При ошибке в RequestIdMiddleware не будет requestId для логирования
- ErrorHandlingMiddleware не сможет обработать все ошибки

**Решение:**
RequestIdMiddleware ПЕРВЫЙ, чтобы все последующие имели доступ к ID.

---

### 6. ❌ Возврат null вместо выброса исключения

**Антипаттерн:**
```csharp
app.MapGet("/api/items/{id}", (Guid id, IItemRepository repo) =>
{
    var item = repo.GetById(id);
    if (item is null)
        return Results.Ok(null); // ❌ Возвращаем null
    return Results.Ok(item);
});
```

**Проблемы:**
- Клиент получает 200 OK с null вместо 404
- Нарушение HTTP семантики
- Клиенту нужно дополнительно проверять на null

**Решение:**
Выбрасывать `NotFoundException`, которая превращается в 404.

---

### 7. ❌ Логирование без контекста

**Антипаттерн:**
```csharp
_logger.LogInformation("Request processed");
```

**Проблемы:**
- Невозможно найти конкретный запрос в логах
- При анализе инцидента нет связи между запросом и логом
- Нет метрик производительности

**Решение:**
Структурированное логирование с requestId, method, path, status, timeMs.

---

### 8. ❌ Прямое создание ErrorResponse в endpoint

**Антипаттерн:**
```csharp
app.MapGet("/api/items/{id}", (Guid id) =>
{
    if (!IsValidGuid(id))
        return Results.BadRequest(new ErrorResponse("invalid_id", "Bad ID", "???"));
        // requestId откуда брать?
});
```

**Проблемы:**
- Трудно получить requestId в endpoint
- Дублирование создания ErrorResponse
- Легко забыть добавить какое-то поле

**Решение:**
Выбрасывать исключения, middleware формирует ErrorResponse с requestId.

---

### 9. ❌ Отсутствие Trim() для строковых данных

**Потенциальная проблема:**
```csharp
if (string.IsNullOrWhiteSpace(request.Name))
    throw new ValidationException("Empty name");

var item = repo.Create(request.Name, request.Price); // Сохраняем с пробелами!
```

**Проблемы:**
- Элементы с лишними пробелами в базе
- Поиск не работает корректно
- Неаккуратный вид в списке

**Решение:**
```csharp
var created = repo.Create(request.Name.Trim(), request.Price);
```

---

### 10. ❌ Игнорирование HTTP семантики

**Антипаттерны:**
- POST возвращает 200 вместо 201
- POST не возвращает заголовок Location
- GET несуществующего ресурса возвращает 200 с null

**Решение:**
Следовать стандартам HTTP:
- 200 OK - успешное чтение
- 201 Created - успешное создание + Location заголовок
- 400 Bad Request - ошибка валидации
- 404 Not Found - ресурс не найден

---

## Вопрос 5: Как бы изменились выводы, если бы масштаб системы увеличился в десять раз?

### Сценарий A: В 10 раз больше запросов в секунду

**Текущее:** ~100 RPS  
**Новое:** ~1,000 RPS

#### Что сломается:

1. **Логирование в консоль**
   - Консольный вывод - медленная операция
   - Станет узким местом производительности

2. **Отсутствие кэширования**
   - `GET /api/items` выполняет сортировку при каждом запросе
   - Без кэширования будет высокая нагрузка на CPU

#### Необходимые изменения:

```csharp
// 1. Асинхронное логирование
builder.Services.AddLogging(opt => 
{
    opt.AddSerilog(); // Вместо консоли
});

// 2. Кэширование ответов
builder.Services.AddResponseCaching();
builder.Services.AddOutputCache();

app.UseResponseCaching();
app.UseOutputCache();

app.MapGet("/api/items", (IItemRepository repo) => 
{
    return Results.Ok(repo.GetAll());
}).CacheOutput(policy => policy.Expire(TimeSpan.FromSeconds(10)));

// 3. Горизонтальное масштабирование
// - Несколько инстансов за load balancer
// - Shared nothing architecture (уже так)
```

#### Выводы остаются верными:
- ✅ Middleware конвейер работает отлично
- ✅ Centralized error handling не становится узким местом
- ⚠️ Нужно оптимизировать логирование

---

### Сценарий B: В 10 раз больше данных

**Текущее:** ~1,000 элементов  
**Новое:** ~10,000 элементов

#### Что сломается:

1. **In-memory хранилище**
   - 10,000 элементов ~ 1 MB (еще приемлемо)
   - Но данные теряются при перезапуске
   - Нет персистентности

2. **Полная сортировка при каждом GET**
   ```csharp
   .OrderBy(x => x.Name) // O(n log n) для каждого запроса
   ```

3. **Отсутствие пагинации**
   - Возвращаем весь список сразу
   - Большой JSON в ответе

#### Необходимые изменения:

```csharp
// 1. Переход на БД
builder.Services.AddDbContext<ItemDbContext>(opt =>
    opt.UseSqlServer(connectionString));

// 2. Пагинация
app.MapGet("/api/items", (int page = 1, int pageSize = 50, ItemDbContext db) =>
{
    var items = db.Items
        .OrderBy(x => x.Name)
        .Skip((page - 1) * pageSize)
        .Take(pageSize)
        .ToList();
    
    return Results.Ok(new 
    { 
        items, 
        page, 
        pageSize,
        total = db.Items.Count() 
    });
});

// 3. Индексы в БД
modelBuilder.Entity<Item>()
    .HasIndex(i => i.Name);
```

#### Выводы изменяются:
- ❌ In-memory не подходит, нужна БД
- ✅ Архитектура с IItemRepository упрощает замену реализации
- ✅ Middleware слой не меняется

---

### Сценарий C: В 10 раз больше endpoints

**Текущее:** 3 endpoints  
**Новое:** 30 endpoints

#### Что сломается:

1. **Все маршруты в Program.cs нечитаемы**
   ```csharp
   // 30 app.Map***() в одном файле 😱
   ```

2. **Нет группировки по ресурсам**
   - Трудно найти конкретный endpoint
   - Нет структуры

#### Необходимые изменения:

```csharp
// Вариант 1: Группы endpoints
var items = app.MapGroup("/api/items");
items.MapGet("", ItemEndpoints.GetAll);
items.MapGet("{id}", ItemEndpoints.GetById);
items.MapPost("", ItemEndpoints.Create);

var orders = app.MapGroup("/api/orders");
// ...

// Вариант 2: Переход на контроллеры
builder.Services.AddControllers();
app.MapControllers();

[ApiController]
[Route("api/items")]
public class ItemsController : ControllerBase 
{
    [HttpGet]
    public IActionResult GetAll() => Ok(_repo.GetAll());
    
    [HttpGet("{id}")]
    public IActionResult GetById(Guid id) { ... }
}
```

#### Выводы изменяются:
- ⚠️ Minimal API теряет преимущество при >20-30 endpoints
- ✅ Middleware архитектура не меняется
- 💡 Контроллеры дают лучшую структурированность

---

### Сценарий D: Распределенная система (несколько инстансов)

**Текущее:** 1 инстанс  
**Новое:** 10 инстансов за load balancer

#### Что сломается:

1. **In-memory хранилище не синхронизируется**
   - Элемент создан на инстансе 1
   - Запрос на инстанс 2 его не видит

2. **Отсутствие distributed tracing**
   - Один запрос может проходить через несколько сервисов
   - Трудно отследить путь

#### Необходимые изменения:

```csharp
// 1. Общая БД
services.AddDbContext<ItemDbContext>(opt =>
    opt.UseSqlServer(sharedConnectionString));

// 2. Распределенный кэш
services.AddStackExchangeRedisCache(opt =>
{
    opt.Configuration = "redis:6379";
});

// 3. Distributed tracing
services.AddOpenTelemetry()
    .WithTracing(builder => builder
        .AddAspNetCoreInstrumentation()
        .AddHttpClientInstrumentation()
        .AddJaegerExporter());

// 4. Sticky sessions НЕ НУЖНЫ
// Наше приложение stateless ✅
```

#### Выводы остаются верными:
- ✅ Stateless архитектура идеальна для горизонтального масштабирования
- ✅ RequestId помогает, но нужен distributed tracing
- ❌ In-memory хранилище несовместимо с множественными инстансами

---

### Сценарий E: В 10 раз больше пользователей одновременно

**Текущее:** 10 одновременных пользователей  
**Новое:** 100 одновременных пользователей

#### Что сломается:

1. **Thread pool exhaustion**
   - Если операции блокирующие
   - Но у нас async/await - ОК ✅

2. **ConcurrentDictionary contention**
   - При очень высокой конкуренции могут быть блокировки
   - Но для 100 пользователей - приемлемо

#### Необходимые изменения:

```csharp
// 1. Продолжаем использовать async/await везде
public async Task<IResult> CreateAsync(CreateItemRequest request)
{
    await _repo.CreateAsync(request); // ✅
}

// 2. Connection pooling в БД (из коробки в EF Core) ✅

// 3. Rate limiting для защиты
builder.Services.AddRateLimiter(opt =>
{
    opt.AddFixedWindowLimiter("fixed", options =>
    {
        options.Window = TimeSpan.FromSeconds(1);
        options.PermitLimit = 10;
    });
});

app.UseRateLimiter();
```

#### Выводы остаются верными:
- ✅ Async/await правильно используется
- ✅ ConcurrentDictionary справляется
- При переходе на БД - connection pooling обеспечит масштабируемость

---

### Сценарий F: В 10 раз больше логов

**Текущее:** 1 GB логов/день  
**Новое:** 10 GB логов/день

#### Что сломается:

1. **Поиск в логах**
   - Grep по 10 GB текста медленный
   - Нужен индексированный поиск

2. **Хранение**
   - 10 GB/день = 3.6 TB/год
   - Дорого хранить

#### Необходимые изменения:

```csharp
// 1. Структурированное логирование
builder.Services.AddSerilog(config => config
    .WriteTo.Elasticsearch(new ElasticsearchSinkOptions(new Uri("http://elasticsearch:9200"))
    {
        AutoRegisterTemplate = true,
        IndexFormat = "app-logs-{0:yyyy.MM.dd}"
    }));

// 2. Log levels по важности
if (app.Environment.IsProduction())
{
    builder.Logging.SetMinimumLevel(LogLevel.Warning);
    // Только Warning и выше в Production
}

// 3. Sampling для трассировки
services.AddOpenTelemetry().WithTracing(builder =>
    builder.SetSampler(new TraceIdRatioBasedSampler(0.1))); // 10% запросов
```

#### Выводы изменяются:
- ❌ Консольное логирование не подходит
- ✅ Структура логов (requestId, method, path, etc.) остается правильной
- 💡 Нужен ELK Stack или аналог

---

### Итоговая таблица применимости решения:

| Масштаб | Решение подходит? | Что менять |
|---------|------------------|------------|
| 10x запросов | ⚠️ Частично | Кэширование, async логирование |
| 10x данных | ❌ Нет | БД, пагинация, индексы |
| 10x endpoints | ⚠️ Частично | Контроллеры или группы |
| 10x инстансов | ❌ Нет | БД, distributed cache |
| 10x пользователей | ✅ Да | Rate limiting опционально |
| 10x логов | ❌ Нет | ELK Stack, sampling |

### Что НЕ меняется при масштабировании:

1. ✅ **Middleware конвейер** - остается эффективным
2. ✅ **Централизованная обработка ошибок** - не становится узким местом
3. ✅ **Единый формат ErrorResponse** - остается актуальным
4. ✅ **Концепция requestId** - становится еще важнее
5. ✅ **Stateless архитектура** - идеальна для масштабирования
6. ✅ **Dependency Injection** - масштабируется отлично

### Главный вывод:

**Архитектурные принципы (разделение ответственности, middleware конвейер, централизованная обработка ошибок) остаются верными при любом масштабе. Меняются только конкретные реализации хранилища, логирования и кэширования.**
