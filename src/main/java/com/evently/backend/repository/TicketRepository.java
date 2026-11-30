package com.evently.backend.repository;
import com.evently.backend.entity.Ticket;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.Optional;
public interface TicketRepository extends JpaRepository<Ticket,Long> {
    long countByBooking_Event_Id(Long id);
    long countByBooking_Event_IdAndCheckedInTrue(Long id);
    java.util.List<Ticket> findByBooking_Id(Long id);

    Optional<Ticket> findByToken(String token);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select t from Ticket t where t.token = :token")
    Optional<Ticket> findByTokenForUpdate(@Param("token") String token);
}
