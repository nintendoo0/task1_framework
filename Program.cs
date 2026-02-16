using Microsoft.AspNetCore.Http.Json;
using System.Text.Json.Serialization;
using Pr1.MinWebService.Domain;
using Pr1.MinWebService.Errors;
using Pr1.MinWebService.Middlewares;
using Pr1.MinWebService.Services;

var builder = WebApplication.CreateBuilder(args);

// Настройка сериализации, чтобы ответы были компактнее
builder.Services.Configure<JsonOptions>(options =>
{
    options.SerializerOptions.DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull;
});

// Swagger для документации API
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(options =>
{
    options.SwaggerDoc("v1", new Microsoft.OpenApi.Models.OpenApiInfo
    {
        Title = "Item Catalog API",
        Version = "v1",
        Description = "REST API для управления каталогом элементов"
    });
});

builder.Services.AddSingleton<IItemRepository, InMemoryItemRepository>();

var app = builder.Build();

// Включаем Swagger UI
app.UseSwagger();
app.UseSwaggerUI(options =>
{
    options.SwaggerEndpoint("/swagger/v1/swagger.json", "Item Catalog API v1");
    options.RoutePrefix = string.Empty; // Swagger UI на корневом пути
});

// Конвейер обработки запросов
app.UseMiddleware<RequestIdMiddleware>();
app.UseMiddleware<ErrorHandlingMiddleware>();
app.UseMiddleware<TimingAndLogMiddleware>();

// Точка доступа для чтения списка
app.MapGet("/api/items", (IItemRepository repo) =>
{
    return Results.Ok(repo.GetAll());
})
.WithName("GetAllItems")
.WithTags("Items")
.Produces<Item[]>(200);

// Точка доступа для чтения по идентификатору
app.MapGet("/api/items/{id:guid}", (Guid id, IItemRepository repo) =>
{
    var item = repo.GetById(id);
    if (item is null)
        throw new NotFoundException("Элемент не найден");

    return Results.Ok(item);
})
.WithName("GetItemById")
.WithTags("Items")
.Produces<Item>(200)
.Produces<ErrorResponse>(404);

// Точка доступа для создания
app.MapPost("/api/items", (HttpContext ctx, CreateItemRequest request, IItemRepository repo) =>
{
    if (string.IsNullOrWhiteSpace(request.Name))
        throw new ValidationException("Поле name не должно быть пустым");

    if (request.Price < 0)
        throw new ValidationException("Поле price не может быть отрицательным");

    var created = repo.Create(request.Name.Trim(), request.Price);

    // Адрес созданного ресурса без привязки к конкретному хосту
    var location = $"/api/items/{created.Id}";
    ctx.Response.Headers.Location = location;

    return Results.Created(location, created);
})
.WithName("CreateItem")
.WithTags("Items")
.Produces<Item>(201)
.Produces<ErrorResponse>(400);

app.Run();

// Нужен для проекта с испытаниями
public partial class Program { }
