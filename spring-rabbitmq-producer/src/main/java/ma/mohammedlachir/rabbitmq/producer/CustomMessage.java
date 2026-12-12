package ma.mohammedlachir.rabbitmq.producer;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class CustomMessage {
    private String messageId;
    private String message;
    private String messageDate;
}
