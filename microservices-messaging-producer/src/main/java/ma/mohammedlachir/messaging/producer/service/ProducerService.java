package ma.mohammedlachir.messaging.producer.service;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import ma.mohammedlachir.messaging.producer.config.RabbitMQConfig;
import ma.mohammedlachir.messaging.producer.domain.User;
import org.springframework.amqp.rabbit.core.RabbitTemplate;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
@Slf4j
public class ProducerService {
    private final RabbitTemplate rabbitTemplate;

    public void envoyer(User user) {
        rabbitTemplate.convertAndSend(RabbitMQConfig.EXCHANGE, RabbitMQConfig.ROUTING_KEY, user);
        log.info("Utilisateur envoyé: {}", user);
    }
}
