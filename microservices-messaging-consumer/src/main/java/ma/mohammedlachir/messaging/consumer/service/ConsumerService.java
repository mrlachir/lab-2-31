package ma.mohammedlachir.messaging.consumer.service;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import ma.mohammedlachir.messaging.consumer.config.RabbitMQConfig;
import ma.mohammedlachir.messaging.consumer.domain.User;
import ma.mohammedlachir.messaging.consumer.repository.UserRepository;
import org.springframework.amqp.rabbit.annotation.RabbitListener;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
@Slf4j
public class ConsumerService {
    private final UserRepository userRepository;

    @RabbitListener(queues = RabbitMQConfig.QUEUE)
    public void recevoir(User user) {
        log.info("Utilisateur reçu: {}", user);
        User enregistre = userRepository.save(user);
        log.info("Utilisateur enregistré: {}", enregistre);
    }
}
