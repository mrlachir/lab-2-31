package ma.mohammedlachir.messaging.consumer.config;

import org.springframework.amqp.core.Binding;
import org.springframework.amqp.core.BindingBuilder;
import org.springframework.amqp.core.DirectExchange;
import org.springframework.amqp.core.Queue;
import org.springframework.amqp.support.converter.Jackson2JsonMessageConverter;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class RabbitMQConfig {
    public static final String EXCHANGE = "user.exchange";
    public static final String QUEUE = "user.queue";
    public static final String ROUTING_KEY = "user.routingkey";

    @Bean
    DirectExchange userExchange() {
        return new DirectExchange(EXCHANGE);
    }

    @Bean
    Queue userQueue() {
        return new Queue(QUEUE);
    }

    @Bean
    Binding userBinding(Queue userQueue, DirectExchange userExchange) {
        return BindingBuilder.bind(userQueue).to(userExchange).with(ROUTING_KEY);
    }

    @Bean
    Jackson2JsonMessageConverter jsonConverter() {
        return new Jackson2JsonMessageConverter("ma.mohammedlachir.messaging.consumer.domain");
    }
}
