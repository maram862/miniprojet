package com.evently.backend.config;

import com.evently.backend.entity.Event;
import com.evently.backend.entity.User;
import com.evently.backend.repository.EventRepository;
import com.evently.backend.repository.UserRepository;
import java.time.LocalDate;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.context.annotation.Configuration;

@Configuration
public class DemoDataConfig implements ApplicationRunner {
    private final UserRepository users;
    private final EventRepository events;
    private final String demoOrganizerEmail;
    private final String demoOrganizerPassword;

    public DemoDataConfig(UserRepository users, EventRepository events,
            @Value("${evently.demo.organizer-email:}") String demoOrganizerEmail,
            @Value("${evently.demo.organizer-password:}") String demoOrganizerPassword) {
        this.users = users;
        this.events = events;
        this.demoOrganizerEmail = demoOrganizerEmail;
        this.demoOrganizerPassword = demoOrganizerPassword;
    }

    @Override
    public void run(ApplicationArguments args) {
        if (demoOrganizerEmail.isBlank() || demoOrganizerPassword.isBlank()) {
            return;
        }

        User organizer = users.findByEmailIgnoreCase(demoOrganizerEmail).orElseGet(() -> {
            User user = new User();
            user.setName("Evently Organizer");
            user.setEmail(demoOrganizerEmail);
            user.setPassword(PasswordUtil.hash(demoOrganizerPassword));
            user.setRole("ORGANIZER");
            return users.save(user);
        });

        for (Event existing : events.findAll()) {
            if (existing.getOrganizer() == null) {
                existing.setOrganizer(organizer);
                events.save(existing);
            }
        }

        if (events.count() == 0) {
            addEvent(organizer, "Elissa Live Concert", "An unforgettable night with Elissa in Tunisia.",
                    "Tunis Sports Palace", LocalDate.of(2027, 4, 18), 80, 500);
            addEvent(organizer, "Nancy Ajram Live", "Nancy Ajram brings the stars to Tunis.",
                    "Amphitheatre of El Jem", LocalDate.of(2027, 5, 22), 100, 800);
            addEvent(organizer, "Mohamed Hamaki", "A spectacular live performance by Mohamed Hamaki.",
                    "Sousse Arena", LocalDate.of(2027, 6, 12), 90, 600);
            addEvent(organizer, "Tunis Summer Festival", "Three stages, international artists and Tunisian summer energy.",
                    "Carthage Amphitheatre", LocalDate.of(2027, 7, 8), 65, 900);
        }
    }

    private void addEvent(User organizer, String title, String description, String location,
            LocalDate date, double price, int capacity) {
        Event event = new Event();
        event.setTitle(title);
        event.setDescription(description);
        event.setLocation(location);
        event.setEventDate(date);
        event.setPrice(price);
        event.setCapacity(capacity);
        event.setOrganizer(organizer);
        events.save(event);
    }
}
