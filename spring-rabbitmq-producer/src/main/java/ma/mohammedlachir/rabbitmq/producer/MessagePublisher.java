package ma.mohammedlachir.rabbitmq.producer;

import java.time.Instant;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.amqp.rabbit.core.RabbitTemplate;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequiredArgsConstructor
@Slf4j
public class MessagePublisher {
    private final RabbitTemplate rabbitTemplate;

    @PostMapping("/publish")
    public String publish(@RequestBody CustomMessage request) {
        if (request.getMessage() == null || request.getMessage().isBlank()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Le message est obligatoire.");
        }

        CustomMessage message = new CustomMessage(
                UUID.randomUUID().toString(), request.getMessage(), Instant.now().toString());
        rabbitTemplate.convertAndSend(MQConfig.EXCHANGE, MQConfig.ROUTING_KEY, message);
        log.info("Message envoyé: {}", message);
        return "Message Published";
    }
}
