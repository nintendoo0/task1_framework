# Simple web service test script
# Run after: dotnet run --urls http://localhost:5000

param([string]$BaseUrl = "http://localhost:5000")

$ErrorActionPreference = "SilentlyContinue"

Write-Host "`n===== Web Service Tests =====" -ForegroundColor Cyan
Write-Host "Base URL: $BaseUrl`n" -ForegroundColor Yellow

$passed = 0
$failed = 0

function Test-Case {
    param([string]$Name, [scriptblock]$Code)
    
    Write-Host "Testing: $Name" -ForegroundColor Yellow
    try {
        if (& $Code) {
            Write-Host "  PASS`n" -ForegroundColor Green
            $script:passed++
        } else {
            Write-Host "  FAIL`n" -ForegroundColor Red
            $script:failed++
        }
    } catch {
        Write-Host "  FAIL: $_`n" -ForegroundColor Red
        $script:failed++
    }
}

# Test 1: Get empty list
Test-Case "Get empty list" {
    $items = Invoke-RestMethod "$BaseUrl/api/items"
    return ($items -is [array])
}

# Test 2: Create item
Test-Case "Create item" {
    $item = Invoke-RestMethod "$BaseUrl/api/items" -Method Post -ContentType "application/json" -Body '{"name":"Laptop","price":1000}'
    $script:itemId = $item.id
    return ($item.id -and $item.name -eq "Laptop" -and $item.price -eq 1000)
}

# Test 3: Get item by ID
Test-Case "Get item by ID" {
    if (-not $script:itemId) { return $false }
    $item = Invoke-RestMethod "$BaseUrl/api/items/$($script:itemId)"
    return ($item.id -eq $script:itemId)
}

# Test 4: Get all items
Test-Case "Get all items" {
    $items = Invoke-RestMethod "$BaseUrl/api/items"
    return ($items.Count -gt 0)
}

# Test 5: Empty name validation
Test-Case "Validation: empty name" {
    try {
        Invoke-RestMethod "$BaseUrl/api/items" -Method Post -ContentType "application/json" -Body '{"name":"","price":100}' -ErrorAction Stop
        return $false
    } catch {
        $status = $_.Exception.Response.StatusCode.value__
        return ($status -eq 400)
    }
}

# Test 6: Negative price validation
Test-Case "Validation: negative price" {
    try {
        Invoke-RestMethod "$BaseUrl/api/items" -Method Post -ContentType "application/json" -Body '{"name":"Test","price":-100}' -ErrorAction Stop
        return $false
    } catch {
        $status = $_.Exception.Response.StatusCode.value__
        return ($status -eq 400)
    }
}

# Test 7: 404 for missing item
Test-Case "404 for non-existent item" {
    try {
        $fakeId = [Guid]::NewGuid()
        Invoke-RestMethod "$BaseUrl/api/items/$fakeId" -ErrorAction Stop
        return $false
    } catch {
        $status = $_.Exception.Response.StatusCode.value__
        return ($status -eq 404)
    }
}

# Test 8: X-Request-Id header
Test-Case "X-Request-Id header present" {
    $response = Invoke-WebRequest "$BaseUrl/api/items" -UseBasicParsing
    return ($response.Headers["X-Request-Id"].Count -gt 0)
}

# Test 9: Zero price allowed
Test-Case "Zero price allowed" {
    $item = Invoke-RestMethod "$BaseUrl/api/items" -Method Post -ContentType "application/json" -Body '{"name":"Free","price":0}'
    return ($item.price -eq 0)
}

# Test 10: Trim whitespace
Test-Case "Name trimming" {
    $item = Invoke-RestMethod "$BaseUrl/api/items" -Method Post -ContentType "application/json" -Body '{"name":"  Test  ","price":100}'
    return ($item.name -eq "Test")
}

# Summary
Write-Host "===== Results =====" -ForegroundColor Cyan
Write-Host "Passed: $passed" -ForegroundColor Green
Write-Host "Failed: $failed" -ForegroundColor Red

if ($failed -eq 0) {
    Write-Host "`nALL TESTS PASSED!" -ForegroundColor Green
    exit 0
} else {
    Write-Host "`nSOME TESTS FAILED" -ForegroundColor Red
    exit 1
}
