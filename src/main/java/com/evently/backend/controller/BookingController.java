package com.evently.backend.controller;

import com.evently.backend.entity.*;
import com.evently.backend.repository.*;
import com.evently.backend.dto.BookingRequest;
import jakarta.servlet.http.HttpSession;
import jakarta.validation.Valid;
import java.time.LocalDateTime;
import java.util.*;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/bookings")
public class BookingController {
    private final BookingRepository bookings;
    private final EventRepository events;
    private final UserRepository users;
    private final TicketRepository tickets;

    public BookingController(BookingRepository bookings, EventRepository events,
            UserRepository users, TicketRepository tickets) {
        this.bookings = bookings;
        this.events = events;
        this.users = users;
        this.tickets = tickets;
    }

    @PostMapping
    @Transactional
    public ResponseEntity<?> create(@Valid @RequestBody BookingRequest request, HttpSession session) {
        if (session.getAttribute("userId") == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Please sign in to book tickets."));
        }
        if (!"USER".equals(session.getAttribute("userRole"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("message", "A participant account is required."));
        }

        Long eventId = request.eventId();
        int quantity = request.quantity();
        Event event = events.findByIdForUpdate(eventId).orElse(null);
        if (event == null) {
            return ResponseEntity.notFound().build();
        }

        long reserved = bookings.reservedForEvent(eventId);
        if (reserved + quantity > event.getCapacity()) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", "Not enough places are available."));
        }

        User user = users.findById((Long) session.getAttribute("userId")).orElseThrow();
        Booking booking = new Booking();
        booking.setUser(user);
        booking.setEvent(event);
        booking.setCustomerName(user.getName());
        booking.setEmail(user.getEmail());
        booking.setQuantity(quantity);
        booking.setTotalPrice(event.getPrice() * quantity);
        booking.setBookingDate(LocalDateTime.now());
        bookings.save(booking);

        for (int i = 0; i < quantity; i++) {
            Ticket ticket = new Ticket();
            ticket.setToken(UUID.randomUUID().toString());
            ticket.setBooking(booking);
            tickets.save(ticket);
        }
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(Map.of("message", "Booking successful.", "bookingId", booking.getId()));
    }

    @GetMapping
    @Transactional(readOnly = true)
    public ResponseEntity<?> all(HttpSession session) {
        if (!"ORGANIZER".equals(session.getAttribute("userRole"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("message", "An organizer account is required."));
        }
        Long organizerId = (Long) session.getAttribute("userId");
        List<Map<String, Object>> result = new ArrayList<>();
        for (Booking booking : bookings.findAll()) {
            Event event = booking.getEvent();
            if (event.getOrganizer() == null
                    || !event.getOrganizer().getId().equals(organizerId)) {
                continue;
            }
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("id", booking.getId());
            item.put("customerName", booking.getCustomerName());
            item.put("email", booking.getEmail());
            item.put("event", Map.of("id", event.getId(), "title", event.getTitle()));
            item.put("eventId", event.getId());
            item.put("quantity", booking.getQuantity());
            item.put("totalPrice", booking.getTotalPrice());
            item.put("bookingDate", booking.getBookingDate());
            result.add(item);
        }
        return ResponseEntity.ok(result);
    }

    @GetMapping("/my")
    @Transactional(readOnly = true)
    public ResponseEntity<?> my(HttpSession session) {
        if (session.getAttribute("userId") == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Please sign in to view your bookings."));
        }
        if (!"USER".equals(session.getAttribute("userRole"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("message", "A participant account is required."));
        }

        List<Map<String, Object>> result = new ArrayList<>();
        for (Booking booking : bookings.findByUser_Id((Long) session.getAttribute("userId"))) {
            Event event = booking.getEvent();
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("id", booking.getId());
            item.put("event", event.getTitle());
            item.put("eventId", event.getId());
            item.put("eventDate", event.getEventDate());
            item.put("location", event.getLocation());
            item.put("quantity", booking.getQuantity());
            item.put("totalPrice", booking.getTotalPrice());
            item.put("bookingDate", booking.getBookingDate());
            result.add(item);
        }
        return ResponseEntity.ok(result);
    }

    @GetMapping("/event/{id}")
    @Transactional(readOnly = true)
    public ResponseEntity<?> byEvent(@PathVariable Long id, HttpSession session) {
        if (session.getAttribute("userId") == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Please sign in to view bookings."));
        }
        if (!"ORGANIZER".equals(session.getAttribute("userRole"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("message", "An organizer account is required."));
        }
        Event event = events.findById(id).orElse(null);
        if (event == null) {
            return ResponseEntity.notFound().build();
        }
        if (event.getOrganizer() == null
                || !event.getOrganizer().getId().equals(session.getAttribute("userId"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("message", "You can only view bookings for your own events."));
        }

        List<Map<String, Object>> result = new ArrayList<>();
        for (Booking booking : bookings.findByEvent_Id(id)) {
            result.add(Map.of(
                    "id", booking.getId(),
                    "customerName", booking.getCustomerName(),
                    "email", booking.getEmail(),
                    "quantity", booking.getQuantity(),
                    "totalPrice", booking.getTotalPrice(),
                    "bookingDate", booking.getBookingDate()));
        }
        return ResponseEntity.ok(result);
    }

    @DeleteMapping("/{id}")
    @Transactional
    public ResponseEntity<?> cancel(@PathVariable Long id, HttpSession session) {
        Long userId = (Long) session.getAttribute("userId");
        if (userId == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Please sign in."));
        }
        Booking booking = bookings.findById(id).orElse(null);
        if (booking == null) {
            return ResponseEntity.notFound().build();
        }
        boolean owner = "USER".equals(session.getAttribute("userRole"))
                && booking.getUser() != null
                && booking.getUser().getId().equals(userId);
        boolean organizer = "ORGANIZER".equals(session.getAttribute("userRole"))
                && booking.getEvent().getOrganizer() != null
                && booking.getEvent().getOrganizer().getId().equals(userId);
        if (!owner && !organizer) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("message", "You cannot cancel this booking."));
        }
        tickets.deleteAll(tickets.findByBooking_Id(id));
        bookings.delete(booking);
        return ResponseEntity.ok(Map.of("message", "Booking cancelled."));
    }
}
