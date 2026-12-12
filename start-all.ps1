param([switch]$SkipBuild)

$ErrorActionPreference = 'Stop'
$modules = @(
    @{ Name = 'spring-rabbitmq-consumer'; Port = 8223 }
    @{ Name = 'microservices-messaging-consumer'; Port = $null }
    @{ Name = 'spring-rabbitmq-producer'; Port = 8123 }
    @{ Name = 'microservices-messaging-producer'; Port = 8081 }
)
$runDir = Join-Path $PSScriptRoot 'run'
$mysqlContainer = 'lab-2-30-mysql'

function Invoke-Docker {
    & docker @args
    if ($LASTEXITCODE -ne 0) { throw "Docker command failed: $($args[0])" }
}

Invoke-Docker version --format '{{.Server.Version}}' | Out-Host
$javaSettings = & {
    $ErrorActionPreference = 'Continue'
    & java -XshowSettings:properties -version 2>&1
}
$javaHomeLine = $javaSettings | ForEach-Object { "$_" } |
    Where-Object { $_ -match '^\s*java\.home\s*=' } | Select-Object -First 1
if (-not $javaHomeLine) { throw 'Could not locate the Java installation.' }
$java = Join-Path ($javaHomeLine -replace '^\s*java\.home\s*=\s*', '') 'bin/java.exe'

$containers = @(Invoke-Docker ps -a --format '{{.Names}}')
if ($containers -contains 'rabbit-server') {
    if ((Invoke-Docker inspect rabbit-server --format '{{.Config.Image}}') -notmatch '(^|/)rabbitmq:3\.12\.9-management$') {
        throw 'rabbit-server exists with a different image. The TP requires rabbitmq:3.12.9-management.'
    }
    if ((Invoke-Docker inspect rabbit-server --format '{{.State.Running}}') -ne 'true') {
        Invoke-Docker start rabbit-server | Out-Host
    }
} else {
    Invoke-Docker run -d --name rabbit-server -p 127.0.0.1:5672:5672 -p 127.0.0.1:15672:15672 rabbitmq:3.12.9-management | Out-Host
}

$rabbitReady = $false
for ($attempt = 0; $attempt -lt 20; $attempt++) {
    & docker exec rabbit-server rabbitmq-diagnostics -q ping | Out-Null
    if ($LASTEXITCODE -eq 0) {
        $rabbitReady = $true
        break
    }
    Start-Sleep -Seconds 2
}
if (-not $rabbitReady) { throw 'RabbitMQ did not start. Check docker logs rabbit-server.' }
Write-Host 'RabbitMQ is ready.'

$mysqlRunning = $containers -contains $mysqlContainer -and
    (Invoke-Docker inspect $mysqlContainer --format '{{.State.Running}}') -eq 'true'
$portInUse = [Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port -contains 3306
if ($portInUse -and -not $mysqlRunning) {
    if (-not $env:TP_MYSQL_USER -or -not $env:TP_MYSQL_PASSWORD) {
        throw 'Port 3306 is occupied. To use your running MySQL, set TP_MYSQL_USER and TP_MYSQL_PASSWORD for an account that can create or use testdb.'
    }
    Write-Host 'Using the existing MySQL service on port 3306.'
} else {
    if ($containers -contains $mysqlContainer) {
        $label = (Invoke-Docker inspect $mysqlContainer --format '{{json .Config.Labels}}' | ConvertFrom-Json).'jee.lab'
        if ($label -ne 'lab-2-30') { throw "The container name $mysqlContainer already belongs to another project." }
        if (-not $mysqlRunning) {
            Invoke-Docker start $mysqlContainer | Out-Host
        }
    } else {
        $rootPassword = [Guid]::NewGuid().ToString('N')
        $mysqlArgs = @(
            'run', '-d', '--name', $mysqlContainer, '--label', 'jee.lab=lab-2-30',
            '-p', '127.0.0.1:3306:3306', '--mount', 'type=volume,src=lab-2-30-mysql-data,dst=/var/lib/mysql',
            '-e', "MYSQL_ROOT_PASSWORD=$rootPassword", '-e', 'MYSQL_DATABASE=testdb',
            '-e', 'MYSQL_USER=tp_rabbit', '-e', 'MYSQL_PASSWORD=tp-rabbit-local', 'mysql:8.0'
        )
        Invoke-Docker @mysqlArgs | Out-Host
    }

    $mysqlReady = $false
    for ($attempt = 0; $attempt -lt 90; $attempt++) {
        & {
            $ErrorActionPreference = 'Continue'
            & docker exec -e MYSQL_PWD=tp-rabbit-local $mysqlContainer mysql --host '127.0.0.1' -utp_rabbit -Dtestdb -Nse 'SELECT 1' 2>$null
        } | Out-Null
        if ($LASTEXITCODE -eq 0) {
            $mysqlReady = $true
            break
        }
        Start-Sleep -Seconds 2
    }
    if (-not $mysqlReady) { throw "MySQL did not become ready. Check docker logs $mysqlContainer." }
    Write-Host 'MySQL testdb is ready on port 3306.'
}

$maven = Get-Command mvn.cmd -ErrorAction SilentlyContinue
$started = @()
New-Item -ItemType Directory -Path $runDir -Force | Out-Null

foreach ($module in $modules) {
    $name = $module.Name
    $moduleDir = Join-Path $PSScriptRoot $name
    $jar = Join-Path $moduleDir "target\$name-1.0.0.jar"
    $pidFile = Join-Path $runDir "$name.pid"
    if (Test-Path -LiteralPath $pidFile) {
        $appPid = Get-Content -LiteralPath $pidFile -TotalCount 1
        if ($appPid -match '^\d+$') {
            $running = Get-CimInstance Win32_Process -Filter "ProcessId = $appPid"
            if ($running.CommandLine -and $running.CommandLine.Contains($jar)) {
                Write-Host "$name is already running (PID $appPid)."
                continue
            }
        }
    }

    if ($module.Port -and ([Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port -contains $module.Port)) {
        throw "Port $($module.Port) is already in use. Free that port before starting $name."
    }

    if (-not $SkipBuild) {
        $wrapper = Join-Path $moduleDir 'mvnw.cmd'
        if ($maven) {
            & $maven.Source -B -ntp -f (Join-Path $moduleDir 'pom.xml') package
        } elseif (Test-Path -LiteralPath $wrapper) {
            & $wrapper -B -ntp -f (Join-Path $moduleDir 'pom.xml') package
        } else {
            throw 'Maven is missing. Install Maven or use the Maven bundled in IntelliJ.'
        }
        if ($LASTEXITCODE -ne 0) { throw "Maven build failed for $name." }
    }
    if (-not (Test-Path -LiteralPath $jar -PathType Leaf)) { throw "Build $name before using -SkipBuild." }

    $out = Join-Path $runDir "$name.log"
    $err = Join-Path $runDir "$name.err.log"
    $process = Start-Process -FilePath $java -ArgumentList @('-jar', ('"' + $jar + '"')) -WorkingDirectory $moduleDir -WindowStyle Hidden -RedirectStandardOutput $out -RedirectStandardError $err -PassThru
    Set-Content -LiteralPath $pidFile -Value $process.Id
    $started += @{ Name = $name; Process = $process; Log = $out; Err = $err }
}

foreach ($app in $started) {
    $deadline = (Get-Date).AddSeconds(120)
    do {
        if ($app.Process.HasExited) {
            Get-Content -LiteralPath $app.Log, $app.Err -Tail 20
            throw "$($app.Name) exited during startup."
        }
        if (Select-String -LiteralPath $app.Log -Pattern 'Started \w+Application in ' -Quiet) {
            Write-Host "$($app.Name) started (PID $($app.Process.Id))."
            break
        }
        if ((Get-Date) -ge $deadline) { throw "Startup timed out for $($app.Name). See $($app.Log)." }
        Start-Sleep -Seconds 1
    } while ($true)
}

Write-Host "Logs: $runDir"
