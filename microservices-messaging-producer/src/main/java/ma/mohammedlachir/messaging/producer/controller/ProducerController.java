package ma.mohammedlachir.messaging.producer.controller;

import lombok.RequiredArgsConstructor;
import ma.mohammedlachir.messaging.producer.domain.User;
import ma.mohammedlachir.messaging.producer.service.ProducerService;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
public class ProducerController {
    private final ProducerService producerService;

    @PostMapping("/produce")
    public String produce(@RequestBody User user) {
        if (user.getUserId() == null || user.getUserId().isBlank() || user.getUserId().length() > 255
                || user.getUserName() == null || user.getUserName().isBlank() || user.getUserName().length() > 255) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "userId et userName sont obligatoires (255 caractères max).");
        }

        producerService.envoyer(user);
        return "User Published";
    }
}
