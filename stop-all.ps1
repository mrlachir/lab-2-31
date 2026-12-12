$ErrorActionPreference = 'Stop'
$runDir = Join-Path $PSScriptRoot 'run'
$modules = @(
    'spring-rabbitmq-producer'
    'microservices-messaging-producer'
    'spring-rabbitmq-consumer'
    'microservices-messaging-consumer'
)

foreach ($name in $modules) {
    $pidFile = Join-Path $runDir "$name.pid"
    if (-not (Test-Path -LiteralPath $pidFile -PathType Leaf)) { continue }

    $appPid = Get-Content -LiteralPath $pidFile -TotalCount 1
    if ($appPid -match '^\d+$') {
        $process = Get-CimInstance Win32_Process -Filter "ProcessId = $appPid"
        $jar = Join-Path $PSScriptRoot "$name\target\$name-1.0.0.jar"
        if ($process.CommandLine -and $process.CommandLine.Contains($jar)) {
            Stop-Process -Id $appPid
            Write-Host "Stopped $name (PID $appPid)."
        }
    }

    Remove-Item -LiteralPath $pidFile
}

Write-Host 'RabbitMQ and MySQL containers are still available.'
