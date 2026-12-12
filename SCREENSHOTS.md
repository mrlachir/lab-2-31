# RabbitMQ TP — Spring Boot mini-projects

## 1. Start the apps in IntelliJ

- **Open Docker Desktop and wait for the engine to start.**
- **Open lab-2-30 in IntelliJ, then select View → Tool Windows → Terminal.**
- **Paste these commands and press Enter.**

  ```powershell
  cd 'C:\Users\PC\Documents\study_5\JEE\labs2\lab-2-30'
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\start-all.ps1
  ```

- **Take screenshot 1 when all four apps show “started” or “already running”.**

## 2. Test from Postman in your browser

- **Open Postman in Chrome or Edge. In the footer, select Desktop Agent.**
  - **If prompted, download and run the Desktop Agent, then return to the browser.** The agent sends requests to `localhost`. [Postman Desktop Agent guide](https://learning.postman.com/docs/getting-started/basics/about-postman-agent)
- **Click Import and select RabbitMQ-TP.postman_collection.json from the lab folder.**
- **Take screenshot 2 for Mini-project 1.**
  - **Open Publish JSON message → Body → Send.** Show `POST http://localhost:8123/publish`, the JSON body, **200 OK**, and `Message Published`.
- **Take screenshot 3 for Mini-project 2.**
  - **Open Publish user 1 - Mohammed Lachir → Body → Send.** Show `POST http://localhost:8081/api/produce`, the JSON body, **200 OK**, and `User Published`.
  - **Send Publish user 2 and Publish user 3 once each.**

## 3. Capture the consumer logs in IntelliJ

- **Open Project → run → spring-rabbitmq-consumer.log.** Capture the `CustomMessage(...)` line showing the message, UUID, and timestamp.
- **Open Project → run → microservices-messaging-consumer.log.** Capture the lines showing the three users received and saved.

## 4. Verify the Spring Boot bindings in RabbitMQ

- **Open RabbitMQ Management and sign in with guest / guest.** [RabbitMQ Management](http://localhost:15672)
- **Click Exchanges → 2ite_micro_message_exchange → Bindings.** Capture the row showing `2ite_micro_message_queue` and `message_routingKey`.
- **Click Exchanges → user.exchange → Bindings.** Capture the row showing `user.queue` and `user.routingkey`.

## 5. Capture the three MySQL rows

- **Return to IntelliJ’s Terminal and run this command.**

  ```powershell
  docker exec -e MYSQL_PWD=tp-rabbit-local lab-2-30-mysql mysql -utp_rabbit -Dtestdb -e "SELECT id, user_id, user_name FROM testdb.user ORDER BY id DESC LIMIT 3;"
  ```

- **Capture the output showing Mohammed Lachir, Salma Benali, and Youssef Amrani.**

## 6. Save the screenshots for the README

- **Press Win+Shift+S, select the area, and click the Windows notification.**
- **Press Ctrl+S and save the PNGs in a screenshots folder inside the repo.**
- **Add the new screenshots to README.md with relative paths.**

  ```markdown
  ![Mini-project 1 - Postman result](screenshots/02-json-postman.png)
  ```
