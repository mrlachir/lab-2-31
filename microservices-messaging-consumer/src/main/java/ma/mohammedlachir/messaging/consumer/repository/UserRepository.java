package ma.mohammedlachir.messaging.consumer.repository;

import ma.mohammedlachir.messaging.consumer.domain.User;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserRepository extends JpaRepository<User, Long> {
}
