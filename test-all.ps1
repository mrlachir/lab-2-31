$ErrorActionPreference = 'Stop'
$runDir = Join-Path $PSScriptRoot 'run'
$messageLog = Join-Path $runDir 'spring-rabbitmq-consumer.log'
$userLog = Join-Path $runDir 'microservices-messaging-consumer.log'
if (-not (Test-Path $messageLog) -or -not (Test-Path $userLog)) {
    throw 'Run start-all.ps1 first so the consumer logs are available.'
}

function Invoke-LabSql([string]$Sql) {
    $mysqlContainer = 'lab-2-30-mysql'
    $running = & docker ps --format '{{.Names}}'
    if ($LASTEXITCODE -ne 0) { throw 'Could not list Docker containers.' }

    if ($running -contains $mysqlContainer) {
        & docker exec -e MYSQL_PWD=tp-rabbit-local $mysqlContainer mysql -utp_rabbit -Dtestdb -NBr -e $Sql
        if ($LASTEXITCODE -ne 0) { throw 'SQL failed in the TP container.' }
        return
    }

    if (-not $env:TP_MYSQL_USER -or -not $env:TP_MYSQL_PASSWORD) {
        throw 'Set TP_MYSQL_USER and TP_MYSQL_PASSWORD for your existing MySQL.'
    }
    $oldPassword = $env:MYSQL_PWD
    try {
        $env:MYSQL_PWD = $env:TP_MYSQL_PASSWORD
        & mysql.exe --host '127.0.0.1' -P3306 "-u$env:TP_MYSQL_USER" -Dtestdb -NBr -e $Sql
        if ($LASTEXITCODE -ne 0) { throw 'SQL failed on the existing MySQL service.' }
    } finally {
        $env:MYSQL_PWD = $oldPassword
    }
}

function Send-Json([string]$Url, [hashtable]$Payload, [string]$Expected) {
    $body = $Payload | ConvertTo-Json -Compress
    $reply = Invoke-WebRequest -UseBasicParsing -Uri $Url -Method Post -Body $body -ContentType 'application/json' -TimeoutSec 10
    if ($reply.StatusCode -ne 200 -or $reply.Content -ne $Expected) {
        throw "Unexpected HTTP result from $Url : $($reply.StatusCode) $($reply.Content)"
    }
    Write-Host "POST $Url -> $($reply.StatusCode) $($reply.Content) | $body"
}

$authorization = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('guest:guest'))
$headers = @{ Authorization = "Basic $authorization" }
$management = 'http://127.0.0.1:15672/api'
$topology = @(
    @{ Exchange = '2ite_micro_message_exchange'; Queue = '2ite_micro_message_queue'; Type = 'topic'; Key = 'message_routingKey' }
    @{ Exchange = 'user.exchange'; Queue = 'user.queue'; Type = 'direct'; Key = 'user.routingkey' }
)
foreach ($route in $topology) {
    $exchange = Invoke-RestMethod "$management/exchanges/%2F/$($route.Exchange)" -Headers $headers -TimeoutSec 10
    $queue = Invoke-RestMethod "$management/queues/%2F/$($route.Queue)" -Headers $headers -TimeoutSec 10
    $bindings = @(Invoke-RestMethod "$management/bindings/%2F/e/$($route.Exchange)/q/$($route.Queue)" -Headers $headers -TimeoutSec 10)
    $binding = $bindings | Where-Object { $_.routing_key -ceq $route.Key }
    if ($exchange.type -cne $route.Type -or -not $exchange.durable -or -not $queue.durable -or $queue.consumers -lt 1 -or -not $binding) {
        throw "RabbitMQ topology or listener is missing for $($route.Exchange)."
    }
    Write-Host "RabbitMQ $($exchange.type) $($exchange.name) -> $($queue.name) [$($route.Key)] | consumers=$($queue.consumers)"
}

$message = 'Je suis Mohammed Lachir de 2ite'
$users = @(
    @{ userId = '1'; userName = 'Mohammed Lachir' }
    @{ userId = '2'; userName = 'Salma Benali' }
    @{ userId = '3'; userName = 'Youssef Amrani' }
)
$messageOffset = @(Get-Content -Encoding UTF8 -LiteralPath $messageLog).Count
$userOffset = @(Get-Content -Encoding UTF8 -LiteralPath $userLog).Count
$lastId = [long](Invoke-LabSql 'SELECT COALESCE(MAX(id), 0) FROM testdb.user')
$statement = "SELECT id, user_id, user_name FROM testdb.user WHERE id > $lastId AND user_id IN ('1', '2', '3') ORDER BY id"

Send-Json 'http://localhost:8123/publish' @{ message = $message } 'Message Published'
foreach ($user in $users) {
    Send-Json 'http://localhost:8081/api/produce' $user 'User Published'
}

$deadline = (Get-Date).AddSeconds(25)
do {
    $messageEntry = Get-Content -Encoding UTF8 -LiteralPath $messageLog |
        Select-Object -Skip $messageOffset |
        Where-Object { $_ -match 'CustomMessage\(messageId=[0-9a-f-]{36}, message=Je suis Mohammed Lachir de 2ite, messageDate=\d{4}-\d\d-\d\dT[0-9:.]+Z\)' }
    $userEntries = @(Get-Content -Encoding UTF8 -LiteralPath $userLog | Select-Object -Skip $userOffset)
    $rows = @(Invoke-LabSql $statement)
    $persisted = @($userEntries | Where-Object { $_ -match 'Utilisateur enregistr.:' })
    if ($messageEntry -and $rows.Count -ge 3 -and $persisted.Count -ge 3) { break }
    if ((Get-Date) -ge $deadline) {
        throw 'A consumer did not finish within 25 seconds. Check both consumer logs in run/.'
    }
    Start-Sleep -Seconds 1
} while ($true)

$expected = @($users | ForEach-Object { "$($_.userId)$([char]9)$($_.userName)" })
$actual = @($rows | ForEach-Object { ($_ -split '\t', 2)[1] })
if ($rows.Count -ne 3 -or (Compare-Object $expected $actual)) {
    throw 'MySQL did not contain exactly the three new users from this run.'
}
foreach ($user in $users) {
    $match = [regex]::Escape("userId=$($user.userId), userName=$($user.userName)")
    if (-not ($userEntries -match "Utilisateur re.u:.*$match") -or -not ($persisted -match $match)) {
        throw "Missing received or persisted log for userId $($user.userId)."
    }
}

Write-Host ''
$messageEntry | Write-Host
$persisted | Write-Host
Write-Host ''
Write-Host "MySQL testdb.user, three new rows:"
$rows | ForEach-Object { $_ -replace '\t', ' | ' } | Write-Host
Write-Host 'PASS - Both endpoints, both consumers, RabbitMQ topology, and MySQL persistence verified.'
