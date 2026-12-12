package ma.mohammedlachir.rabbitmq.producer;

import org.springframework.amqp.core.Binding;
import org.springframework.amqp.core.BindingBuilder;
import org.springframework.amqp.core.Queue;
import org.springframework.amqp.core.TopicExchange;
import org.springframework.amqp.support.converter.Jackson2JsonMessageConverter;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class MQConfig {
    public static final String EXCHANGE = "2ite_micro_message_exchange";
    public static final String QUEUE = "2ite_micro_message_queue";
    public static final String ROUTING_KEY = "message_routingKey";

    @Bean
    TopicExchange messageExchange() {
        return new TopicExchange(EXCHANGE);
    }

    @Bean
    Queue messageQueue() {
        return new Queue(QUEUE);
    }

    @Bean
    Binding messageBinding(Queue messageQueue, TopicExchange messageExchange) {
        return BindingBuilder.bind(messageQueue).to(messageExchange).with(ROUTING_KEY);
    }

    @Bean
    Jackson2JsonMessageConverter jsonConverter() {
        return new Jackson2JsonMessageConverter("ma.mohammedlachir.rabbitmq.producer");
    }
}
