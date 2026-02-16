# Архитектурное пояснение

## Оглавление
1. [Общая концепция](#общая-концепция)
2. [Почему Minimal API](#почему-minimal-api)
3. [Конвейер middleware](#конвейер-middleware)
4. [Разделение ответственности](#разделение-ответственности)
5. [Обработка ошибок](#обработка-ошибок)
6. [Масштабируемость решения](#масштабируемость-решения)

---

## Общая концепция

Архитектура веб-службы построена на принципе **разделения ответственности** и **конвейерной обработки запросов**. Каждый компонент системы выполняет одну четко определенную функцию и может быть изменен или заменен независимо от других компонентов.

### Ключевые архитектурные решения

```
Запрос → RequestIdMiddleware → ErrorHandlingMiddleware → TimingAndLogMiddleware → Endpoint → Ответ
```

Такая организация гарантирует, что:
- Каждый запрос получает уникальный идентификатор
- Все исключения обрабатываются централизованно
- Все запросы логируются с метриками времени выполнения
- Бизнес-логика в endpoint остается чистой и не знает о деталях логирования и обработки ошибок

---

## Почему Minimal API

### Преимущества выбранного подхода

**1. Простота и читаемость**

Minimal API позволяет описать endpoint в одном выражении без создания контроллеров:

```csharp
app.MapGet("/api/items", (IItemRepository repo) => Results.Ok(repo.GetAll()));
```

Вместо традиционного подхода с контроллером:
```csharp
[ApiController]
[Route("api/items")]
public class ItemsController : ControllerBase 
{
    private readonly IItemRepository _repo;
    
    [HttpGet]
    public IActionResult GetAll() => Ok(_repo.GetAll());
}
```

**2. Меньше шаблонного кода (boilerplate)**

Не нужно создавать классы контроллеров, атрибуты маршрутизации разбросаны по меньшему количеству мест, что упрощает понимание структуры приложения.

**3. Производительность**

Minimal API использует source generators и имеет меньше аллокаций памяти по сравнению с контроллерами. Для небольших служб это дает заметный прирост производительности.

**4. Dependency Injection из коробки**

Зависимости автоматически разрешаются из контейнера:
```csharp
app.MapPost("/api/items", (HttpContext ctx, CreateItemRequest request, IItemRepository repo) => { ... });
```

### Когда стоит использовать Minimal API

- ✅ Микросервисы и небольшие API
- ✅ Прототипирование
- ✅ Обучение основам ASP.NET Core
- ✅ API с небольшим количеством endpoints (до 20-30)

### Когда лучше использовать контроллеры

- ❌ Большие монолитные приложения
- ❌ Когда нужны сложные фильтры действий
- ❌ Когда важна строгая структуризация по папкам/контроллерам

---

## Конвейер middleware

### Порядок middleware имеет значение

Middleware выполняются в порядке регистрации. В нашем случае:

```csharp
app.UseMiddleware<RequestIdMiddleware>();      // 1. Генерация ID
app.UseMiddleware<ErrorHandlingMiddleware>();  // 2. Обработка ошибок
app.UseMiddleware<TimingAndLogMiddleware>();   // 3. Замер времени
// 4. Endpoints
```

### Почему именно такой порядок?

#### 1. RequestIdMiddleware - первый

**Причина:** Все остальные middleware и endpoints должны иметь доступ к requestId.

```csharp
public Task Invoke(HttpContext context)
{
    _ = RequestId.GetOrCreate(context);  // Сохраняет ID в context.Items
    return _next(context);
}
```

Если бы это было не первым, при возникновении ошибки на ранней стадии у нас не было бы requestId для логирования.

#### 2. ErrorHandlingMiddleware - второй

**Причина:** Должен оборачивать весь оставшийся конвейер в try-catch.

```csharp
try 
{
    await _next(context);  // Выполняем весь остальной конвейер
}
catch (DomainException ex) 
{
    // Обрабатываем ошибку
}
```

Это гарантирует, что любое исключение из любого места ниже по конвейеру будет обработано и преобразовано в единый формат ошибки.

#### 3. TimingAndLogMiddleware - третий

**Причина:** Должен измерять время выполнения бизнес-логики (endpoints), но не middleware обработки ошибок.

```csharp
var sw = Stopwatch.StartNew();
await _next(context);  // Выполняем endpoints
sw.Stop();
_logger.LogInformation(..., sw.ElapsedMilliseconds);
```

Если бы он был перед ErrorHandlingMiddleware, то измерял бы также и время формирования ответа об ошибке.

### Альтернативный порядок (антипаттерн)

❌ **Неправильно:**
```csharp
app.UseMiddleware<TimingAndLogMiddleware>();
app.UseMiddleware<RequestIdMiddleware>();
app.UseMiddleware<ErrorHandlingMiddleware>();
```

**Проблемы:**
- При ошибке в TimingAndLogMiddleware не будет requestId
- ErrorHandlingMiddleware не поймает ошибки из TimingAndLogMiddleware
- Логирование не будет работать для ошибок

---

## Разделение ответственности

### Слоистая архитектура

```
┌─────────────────────────────────────┐
│         Program.cs                  │  ← Точка входа, конфигурация
│  (конфигурация и маршрутизация)     │
└─────────────────────────────────────┘
              ↓
┌─────────────────────────────────────┐
│         Middlewares/                │  ← Сквозная функциональность
│  - RequestIdMiddleware              │
│  - ErrorHandlingMiddleware          │
│  - TimingAndLogMiddleware           │
└─────────────────────────────────────┘
              ↓
┌─────────────────────────────────────┐
│         Domain/                     │  ← Модели предметной области
│  - Item                             │
│  - CreateItemRequest                │
│  - ErrorResponse                    │
└─────────────────────────────────────┘
              ↓
┌─────────────────────────────────────┐
│         Services/                   │  ← Бизнес-логика
│  - IItemRepository                  │
│  - InMemoryItemRepository           │
└─────────────────────────────────────┘
              ↓
┌─────────────────────────────────────┐
│         Errors/                     │  ← Исключения предметной области
│  - DomainException                  │
│  - NotFoundException                │
│  - ValidationException              │
└─────────────────────────────────────┘
```

### Принцип единственной ответственности (SRP)

Каждый класс имеет одну причину для изменения:

| Компонент | Ответственность | Причина изменения |
|-----------|----------------|-------------------|
| `RequestIdMiddleware` | Генерация ID запроса | Изменение логики генерации ID |
| `ErrorHandlingMiddleware` | Преобразование исключений в ответы | Изменение формата ошибок |
| `TimingAndLogMiddleware` | Логирование метрик | Изменение формата логов |
| `InMemoryItemRepository` | Хранение данных | Смена хранилища (Redis, БД) |
| `DomainException` | Базовое исключение | Добавление новых полей |
| `Item` | Модель данных | Изменение структуры данных |

### Зависимости между компонентами

```
Program.cs
  ↓ использует
Services (IItemRepository)
  ↓ использует
Domain (Item, CreateItemRequest)
  ↓ может выбросить
Errors (ValidationException, NotFoundException)
  ↓ перехватывается
Middlewares (ErrorHandlingMiddleware)
  ↓ использует
Domain (ErrorResponse)
```

**Важно:** Зависимости идут в одном направлении (сверху вниз). Нет циклических зависимостей.

---

## Обработка ошибок

### Централизованная vs распределенная обработка

#### ✅ Централизованная (наш подход)

**Преимущества:**
- Единый формат ошибок для всего API
- Бизнес-логика не содержит код обработки HTTP ответов
- Легко изменить формат ответа для всех endpoints сразу
- Гарантированное логирование всех ошибок

**Реализация:**
```csharp
// В endpoint - просто выбрасываем исключение
if (string.IsNullOrWhiteSpace(request.Name))
    throw new ValidationException("Поле name не должно быть пустым");

// Middleware обрабатывает
catch (DomainException ex)
{
    await WriteError(context, ex.StatusCode, ex.Code, ex.Message, requestId);
}
```

#### ❌ Распределенная (антипаттерн)

```csharp
// В каждом endpoint приходится дублировать логику
app.MapPost("/api/items", (CreateItemRequest request) => 
{
    if (string.IsNullOrWhiteSpace(request.Name))
        return Results.BadRequest(new { error = "Invalid name" }); // 😞 нет requestId
    
    // ...
});

app.MapGet("/api/items/{id}", (Guid id) => 
{
    if (item is null)
        return Results.NotFound(new { message = "Not found" }); // 😞 другой формат
    
    // ...
});
```

**Проблемы:**
- Разные форматы ошибок в разных endpoints
- Дублирование кода
- Забываем добавлять requestId
- Сложно изменить формат глобально

### Иерархия исключений

```
Exception
  ↓
DomainException (abstract)
  ├─ ValidationException (400)
  └─ NotFoundException (404)
```

**Преимущества подхода:**
- Каждое исключение знает свой HTTP статус код
- Можно обрабатывать разные типы ошибок по-разному
- Легко добавить новый тип ошибки (например, `ConflictException`)

**Пример добавления нового исключения:**
```csharp
public sealed class ConflictException : DomainException
{
    public ConflictException(string message)
        : base(code: "conflict", message: message, statusCode: 409)
    {
    }
}
```

Middleware автоматически обработает его корректно без изменений!

---

## Масштабируемость решения

### Что происходит, если масштаб увеличится в 10 раз?

#### Сценарий 1: В 10 раз больше запросов (RPS)

**Текущее решение:**
- ✅ `ConcurrentDictionary` - потокобезопасен
- ✅ Minimal API - высокая производительность
- ⚠️ Логирование в консоль может стать узким местом

**Необходимые изменения:**
```csharp
// Добавить асинхронное логирование
builder.Services.AddLogging(options => 
{
    options.AddConsole(opt => opt.QueueBehavior = QueueBehavior.Default);
});

// Добавить кэширование для GET /api/items
app.UseResponseCaching();
```

#### Сценарий 2: В 10 раз больше данных (элементов)

**Текущее решение:**
- ❌ In-memory хранилище не подходит (нагрузка на RAM)
- ❌ Нет пагинации
- ❌ Полная сортировка при каждом запросе

**Необходимые изменения:**

```csharp
// 1. Перейти на БД (Entity Framework Core)
builder.Services.AddDbContext<ItemDbContext>(options =>
    options.UseSqlServer(connectionString));

// 2. Добавить пагинацию
app.MapGet("/api/items", (int page = 1, int pageSize = 50, IItemRepository repo) =>
{
    var items = repo.GetPaged(page, pageSize);
    return Results.Ok(items);
});

// 3. Добавить индексы в БД
modelBuilder.Entity<Item>()
    .HasIndex(i => i.Name);
```

#### Сценарий 3: В 10 раз больше endpoints

**Текущее решение:**
- ⚠️ Все маршруты в `Program.cs` станут нечитаемыми
- ⚠️ Сложно поддерживать

**Необходимые изменения:**

```csharp
// Переход на группы endpoints
var items = app.MapGroup("/api/items");
items.MapGet("", ItemEndpoints.GetAll);
items.MapGet("{id}", ItemEndpoints.GetById);
items.MapPost("", ItemEndpoints.Create);

// Или переход на контроллеры
builder.Services.AddControllers();
```

#### Сценарий 4: Распределенная система (несколько инстансов)

**Текущее решение:**
- ❌ In-memory хранилище не синхронизируется между инстансами
- ✅ Stateless middleware - хорошо для горизонтального масштабирования

**Необходимые изменения:**

```csharp
// 1. Общая БД для всех инстансов
services.AddDbContext<ItemDbContext>();

// 2. Распределенный кэш
services.AddStackExchangeRedisCache(options =>
{
    options.Configuration = "redis:6379";
});

// 3. Сессии в Redis (если нужны)
services.AddSession(options =>
{
    options.Cookie.IsEssential = true;
});
```

### Границы применимости текущего решения

| Метрика | Текущее решение | Критическая точка | Решение |
|---------|----------------|-------------------|---------|
| Запросов в секунду | < 1000 | > 5000 | Кэширование, балансировка |
| Элементов в памяти | < 10,000 | > 100,000 | Переход на БД |
| Одновременных пользователей | < 100 | > 500 | Horizontal scaling |
| Размер логов | < 1 GB/день | > 10 GB/день | ELK Stack, Serilog |

---

## Типовые ошибки и антипаттерны

### 1. ❌ Обработка ошибок в каждом endpoint

```csharp
// ПЛОХО
app.MapPost("/api/items", (CreateItemRequest request) => 
{
    try 
    {
        // логика
    }
    catch (Exception ex)
    {
        return Results.Problem(ex.Message); // Нет requestId, разные форматы
    }
});
```

**Почему плохо:** Дублирование кода, разные форматы ошибок.

**Решение:** Централизованный ErrorHandlingMiddleware.

### 2. ❌ Валидация после сохранения

```csharp
// ПЛОХО
app.MapPost("/api/items", (CreateItemRequest request, IItemRepository repo) => 
{
    var item = repo.Create(request.Name, request.Price); // Создали
    
    if (item.Price < 0) // Проверили после
        throw new ValidationException("Invalid price");
        
    return Results.Created($"/api/items/{item.Id}", item);
});
```

**Почему плохо:** Данные уже в хранилище, откатить сложно.

**Решение:** Валидация ДО сохранения.

### 3. ❌ Middleware не вызывает _next

```csharp
// ПЛОХО
public async Task Invoke(HttpContext context)
{
    var requestId = GenerateId();
    context.Items["requestId"] = requestId;
    // Забыли вызвать await _next(context);
}
```

**Почему плохо:** Конвейер прерывается, endpoints не выполняются.

**Решение:** Всегда вызывать `await _next(context)`.

### 4. ❌ Использование обычного Dictionary в многопоточной среде

```csharp
// ПЛОХО
private readonly Dictionary<Guid, Item> _items = new();

public Item Create(string name, decimal price)
{
    var item = new Item(Guid.NewGuid(), name, price);
    _items[item.Id] = item; // Race condition!
    return item;
}
```

**Почему плохо:** Dictionary не потокобезопасен, возможна порча данных.

**Решение:** `ConcurrentDictionary<Guid, Item>`.

### 5. ❌ Логирование без контекста

```csharp
// ПЛОХО
_logger.LogInformation("Request processed"); // Какой запрос?
```

**Почему плохо:** Невозможно найти конкретный запрос в логах.

**Решение:** Всегда добавлять requestId, метод, путь.

---

## Выводы

### Архитектурные преимущества решения

1. **Модульность**: Каждый компонент независим и заменяем
2. **Согласованность**: Единый формат ошибок, единое логирование
3. **Трассируемость**: RequestId связывает запрос с логами
4. **Простота**: Minimal API убирает лишний шаблонный код
5. **Производительность**: ConcurrentDictionary, Minimal API, эффективное логирование
6. **Расширяемость**: Легко добавить новые middleware, endpoints, типы ошибок

### Границы применимости

Это решение хорошо работает для:
- Прототипов и MVP
- Микросервисов с небольшим API
- Обучения основам ASP.NET Core

Для больших систем потребуется:
- Переход на БД вместо in-memory
- Добавление пагинации и фильтрации
- Возможно, переход на контроллеры при >30 endpoints
- Структурированное логирование (Serilog + ELK)
- Мониторинг (Prometheus, Grafana)

### Ответы на контрольные вопросы

**1. Независимая и зависимая переменные**

- **Независимая**: Тип запроса (GET/POST), валидность данных
- **Зависимая**: Время выполнения запроса, формат ответа (успех/ошибка)

**2. Угрозы валидности эксперимента**

- Данные в памяти теряются при перезапуске (внешняя валидность)
- Одиночный экземпляр не показывает проблем распределенной системы
- Малое количество данных не показывает проблемы производительности

**3. Ядро каркаса vs приложение**

- **Ядро**: Middleware (конвейер обработки), DI, маршрутизация
- **Приложение**: Бизнес-логика (Item, валидация), конкретные endpoints

**4. Типовые антипаттерны**

- Обработка ошибок в endpoint вместо middleware
- Dictionary вместо ConcurrentDictionary
- Отсутствие requestId в ответах
- Валидация после сохранения данных

**5. Изменение масштаба в 10 раз**

- Нужна БД вместо in-memory
- Нужна пагинация
- Нужно кэширование
- Нужно асинхронное логирование
- Minimal API остается применимым, но возможен переход на контроллеры
