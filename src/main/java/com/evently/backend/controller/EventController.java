package com.evently.backend.controller;

import com.evently.backend.entity.*;
import com.evently.backend.repository.*;
import com.evently.backend.dto.EventRequest;
import jakarta.servlet.http.HttpSession;
import jakarta.validation.Valid;
import java.util.*;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/events")
public class EventController {
    private final EventRepository events;
    private final UserRepository users;
    private final BookingRepository bookings;
    private final TicketRepository tickets;

    public EventController(EventRepository events, UserRepository users,
            BookingRepository bookings, TicketRepository tickets) {
        this.events = events;
        this.users = users;
        this.bookings = bookings;
        this.tickets = tickets;
    }

    private Long userId(HttpSession session) {
        return (Long) session.getAttribute("userId");
    }

    private boolean isOrganizer(HttpSession session) {
        return userId(session) != null && "ORGANIZER".equals(session.getAttribute("userRole"));
    }

    private ResponseEntity<Map<String, String>> organizerRequired() {
        return ResponseEntity.status(HttpStatus.FORBIDDEN)
                .body(Map.of("message", "An organizer account is required."));
    }

    private Map<String, Object> eventData(Event event) {
        Map<String, Object> item = new LinkedHashMap<>();
        item.put("id", event.getId());
        item.put("title", event.getTitle());
        item.put("description", event.getDescription());
        item.put("location", event.getLocation());
        item.put("eventDate", event.getEventDate());
        item.put("price", event.getPrice());
        item.put("capacity", event.getCapacity());
        item.put("organizer", event.getOrganizer() == null ? "" : event.getOrganizer().getName());
        long reserved = bookings.reservedForEvent(event.getId());
        item.put("reserved", reserved);
        item.put("remaining", Math.max(0, event.getCapacity() - reserved));
        return item;
    }

    @GetMapping
    @Transactional(readOnly = true)
    public List<Map<String, Object>> all() {
        return events.findAll().stream()
                .filter(event -> bookings.reservedForEvent(event.getId()) < event.getCapacity())
                .map(this::eventData)
                .toList();
    }

    @GetMapping("/{id}")
    @Transactional(readOnly = true)
    public ResponseEntity<?> one(@PathVariable Long id) {
        Event event = events.findById(id).orElse(null);
        if (event == null) {
            return ResponseEntity.notFound().build();
        }
        return ResponseEntity.ok(eventData(event));
    }

    @PostMapping
    @Transactional
    public ResponseEntity<?> create(@Valid @RequestBody EventRequest request, HttpSession session) {
        if (!isOrganizer(session)) {
            return organizerRequired();
        }
        User organizer = users.findById(userId(session)).orElseThrow();
        Event event = new Event();
        applyRequest(event, request);
        event.setOrganizer(organizer);
        Event saved = events.save(event);
        return ResponseEntity.status(HttpStatus.CREATED).body(eventData(saved));
    }

    @PutMapping("/{id}")
    @Transactional
    public ResponseEntity<?> update(@PathVariable Long id, @Valid @RequestBody EventRequest request,
            HttpSession session) {
        if (!isOrganizer(session)) {
            return organizerRequired();
        }
        Event event = events.findByIdForUpdate(id).orElse(null);
        if (event == null) {
            return ResponseEntity.notFound().build();
        }
        if (event.getOrganizer() == null || !event.getOrganizer().getId().equals(userId(session))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("message", "You can only edit your own events."));
        }
        if (request.capacity() < bookings.reservedForEvent(id)) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", "Capacity cannot be lower than the number of tickets already reserved."));
        }
        applyRequest(event, request);
        return ResponseEntity.ok(eventData(events.save(event)));
    }

    @DeleteMapping("/{id}")
    @Transactional
    public ResponseEntity<?> delete(@PathVariable Long id, HttpSession session) {
        if (!isOrganizer(session)) {
            return organizerRequired();
        }
        Event event = events.findByIdForUpdate(id).orElse(null);
        if (event == null) {
            return ResponseEntity.notFound().build();
        }
        if (event.getOrganizer() == null || !event.getOrganizer().getId().equals(userId(session))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("message", "You can only delete your own events."));
        }
        if (bookings.countByEvent_Id(id) > 0) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", "An event with bookings cannot be deleted."));
        }
        events.delete(event);
        return ResponseEntity.ok(Map.of("message", "Event deleted."));
    }

    @GetMapping("/organizer/mine")
    @Transactional(readOnly = true)
    public ResponseEntity<?> mine(HttpSession session) {
        if (!isOrganizer(session)) {
            return organizerRequired();
        }
        return ResponseEntity.ok(events.findByOrganizer_Id(userId(session)).stream()
                .map(this::eventData)
                .toList());
    }

    @GetMapping("/{id}/dashboard")
    @Transactional(readOnly = true)
    public ResponseEntity<?> dashboard(@PathVariable Long id, HttpSession session) {
        if (!isOrganizer(session)) {
            return organizerRequired();
        }
        Event event = events.findById(id).orElse(null);
        if (event == null) {
            return ResponseEntity.notFound().build();
        }
        if (event.getOrganizer() == null || !event.getOrganizer().getId().equals(userId(session))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("message", "You can only view statistics for your own events."));
        }
        long reserved = bookings.reservedForEvent(id);
        return ResponseEntity.ok(Map.of(
                "capacity", event.getCapacity(),
                "reserved", reserved,
                "remaining", Math.max(0, event.getCapacity() - reserved),
                "attendees", tickets.countByBooking_Event_IdAndCheckedInTrue(id),
                "tickets", tickets.countByBooking_Event_Id(id),
                "bookingCount", bookings.countByEvent_Id(id),
                "revenue", bookings.revenueForEvent(id)));
    }

    private void applyRequest(Event event, EventRequest request) {
        event.setTitle(request.title().trim());
        event.setDescription(request.description());
        event.setLocation(request.location().trim());
        event.setEventDate(request.eventDate());
        event.setPrice(request.price());
        event.setCapacity(request.capacity());
    }
}
