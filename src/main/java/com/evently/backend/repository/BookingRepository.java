package com.evently.backend.repository;
import com.evently.backend.entity.Booking;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.List;
public interface BookingRepository extends JpaRepository<Booking,Long> {
    List<Booking> findByUser_Id(Long id);
    List<Booking> findByEvent_Id(Long id);
    long countByEvent_Id(Long id);

    @Query("select coalesce(sum(b.quantity),0) from Booking b where b.event.id=:id")
    Long reservedForEvent(@Param("id") Long id);

    @Query("select coalesce(sum(b.totalPrice),0) from Booking b where b.event.id=:id")
    Double revenueForEvent(@Param("id") Long id);
}
