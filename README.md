# RabbitMQ TP — Mohammed Lachir

Four independent Maven projects demonstrate JSON messaging and persistence with RabbitMQ 3.12.9 and Spring Boot. Java packages use `ma.mohammedlachir`.

| Project | Role | Local port |
| --- | --- | --- |
| `spring-rabbitmq-producer` | Accepts JSON at `POST /publish` and adds a UUID and UTC timestamp | 8123 |
| `spring-rabbitmq-consumer` | Logs each received `CustomMessage` | 8223 |
| `microservices-messaging-producer` | Publishes users from `POST /api/produce` | 8081 |
| `microservices-messaging-consumer` | Receives users and saves them in MySQL with Spring Data JPA | No HTTP server |

## Start on Windows

1. Open Docker Desktop and wait for the engine to start.
2. Open PowerShell and check the tools.

   ```powershell
   Set-Location 'C:\Users\PC\Documents\study_5\JEE\labs2\lab-2-30'
   java -version
   mvn -v
   docker version
   ```

   Use Java 17 or newer. Maven builds each project from its own `pom.xml`. If Maven is absent from PATH, use an available `mvnw.cmd` in the project or build in IntelliJ with its bundled Maven and use `-SkipBuild` below.

3. Start the containers and the four apps.

   ```powershell
   .\start-all.ps1
   ```

   If Windows PowerShell blocks the script, use `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\start-all.ps1`. If all four JARs are already built, use `.\start-all.ps1 -SkipBuild`. The script starts missing services and writes application logs to `run\`.

4. Run the end-to-end test.

   ```powershell
   .\test-all.ps1
   ```

   The script confirms both RabbitMQ routes, sends the text message and three users, checks the consumer logs, and verifies exactly three new rows from the run. Each rerun adds three rows to the database.

To open the projects in IntelliJ, use **File → Open** on a project's `pom.xml` and import it as Maven. Select JDK 17 or newer. With the containers running and those application ports free, use the green run button next to the `main` method in each project. Start the two consumers before publishing messages. The PowerShell test expects the log files created by `start-all.ps1`.

## RabbitMQ

Open the [RabbitMQ management UI](http://localhost:15672) and sign in with `guest` / `guest`. Applications use AMQP port 5672. Spring declares this topology automatically.

| Exchange | Type | Queue | Routing key |
| --- | --- | --- | --- |
| `2ite_micro_message_exchange` | Topic | `2ite_micro_message_queue` | `message_routingKey` |
| `user.exchange` | Direct | `user.queue` | `user.routingkey` |

Both flows use JSON. The listener's concrete parameter type tells Jackson which local Java class to populate. This allows Producer and Consumer packages to differ. [Spring AMQP message conversion](https://docs.spring.io/spring-amqp/reference/3.2/amqp/message-converters.html)

## MySQL database

The startup script creates or reuses the dedicated Docker container `lab-2-30-mysql` when port 3306 is available. MySQL initializes `testdb`, and Hibernate creates or updates the `user` table. The named Docker volume `lab-2-30-mysql-data` stores the rows across restarts. The Docker MySQL image initializes the database and application account on first use. [MySQL Docker image](https://hub.docker.com/_/mysql)

| Connection field | Local TP value |
| --- | --- |
| Host and port | `127.0.0.1:3306` |
| Database | `testdb` |
| User | `tp_rabbit` |
| Password | `tp-rabbit-local` |

If a MySQL service is already using port 3306, set `TP_MYSQL_USER` and `TP_MYSQL_PASSWORD` in the same PowerShell session before starting. Use credentials for an account that can create `testdb` or that already has permission to create and update tables in it. Install or put `mysql.exe` on PATH to use `test-all.ps1` with that existing server.

Run this SQL from PowerShell against the dedicated container.

```powershell
docker exec -e MYSQL_PWD=tp-rabbit-local lab-2-30-mysql mysql -utp_rabbit -Dtestdb -e "SELECT id, user_id, user_name FROM testdb.user ORDER BY id DESC LIMIT 3;"
```

## Send requests in Postman

In Postman, click **Import** and select `RabbitMQ-TP.postman_collection.json`. The collection has the text-message POST and three separate user POSTs. A successful request returns HTTP 200 with `Message Published` or `User Published`. Open [SCREENSHOTS.md](SCREENSHOTS.md) for the exact views and commands for the report.

## Stop the applications

```powershell
.\stop-all.ps1
```

The script stops the four Java processes it started. RabbitMQ and MySQL remain available, and stored rows are preserved.
