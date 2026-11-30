package com.evently.backend.controller;

import com.evently.backend.entity.*;
import com.evently.backend.repository.*;
import jakarta.servlet.http.HttpSession;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.transaction.annotation.Transactional;
import java.util.*;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/tickets")
public class TicketController {
    private final TicketRepository tickets;
    private final BookingRepository bookings;

    public TicketController(TicketRepository tickets, BookingRepository bookings) {
        this.tickets = tickets;
        this.bookings = bookings;
    }

    @GetMapping("/booking/{id}")
    @Transactional(readOnly = true)
    public ResponseEntity<?> byBooking(@PathVariable Long id, HttpSession session) {
        if (session.getAttribute("userId") == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Please sign in to view tickets."));
        }
        Booking booking = bookings.findById(id).orElse(null);
        if (booking == null) {
            return ResponseEntity.notFound().build();
        }

        boolean owner = "USER".equals(session.getAttribute("userRole"))
                && booking.getUser() != null
                && booking.getUser().getId().equals(session.getAttribute("userId"));
        boolean organizer = "ORGANIZER".equals(session.getAttribute("userRole"))
                && booking.getEvent().getOrganizer() != null
                && booking.getEvent().getOrganizer().getId().equals(session.getAttribute("userId"));
        if (!owner && !organizer) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("message", "You cannot access these tickets."));
        }

        return ResponseEntity.ok(tickets.findByBooking_Id(id).stream()
                .map(ticket -> Map.of(
                        "id", ticket.getId(),
                        "token", ticket.getToken(),
                        "checkedIn", ticket.isCheckedIn()))
                .toList());
    }

    @PostMapping("/{token}/check-in")
    @Transactional
    public ResponseEntity<?> checkIn(@PathVariable String token, HttpSession session) {
        if (session.getAttribute("userId") == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Please sign in to validate tickets."));
        }
        if (!"ORGANIZER".equals(session.getAttribute("userRole"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("message", "An organizer account is required."));
        }

        Ticket ticket = tickets.findByTokenForUpdate(token).orElse(null);
        if (ticket == null) {
            return ResponseEntity.notFound().build();
        }

        Event event = ticket.getBooking().getEvent();
        if (event.getOrganizer() == null
                || !event.getOrganizer().getId().equals(session.getAttribute("userId"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("message", "You can only validate tickets for your own events."));
        }
        if (ticket.isCheckedIn()) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", "This ticket has already been checked in."));
        }

        ticket.setCheckedIn(true);
        tickets.save(ticket);
        return ResponseEntity.ok(Map.of("message", "Ticket checked in successfully."));
    }
}
