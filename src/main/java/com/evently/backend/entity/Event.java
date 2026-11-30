package com.evently.backend.entity;

import jakarta.persistence.*;
import java.time.LocalDate;

@Entity
@Table(name="events")
public class Event {
    @Id @GeneratedValue(strategy=GenerationType.IDENTITY)
    private Long id;
    private String title;
    @Column(length=2000)
    private String description;
    private String location;
    private LocalDate eventDate;
    private double price;
    private int capacity = 100;

    @ManyToOne
    @JoinColumn(name="organizer_id")
    private User organizer;

    public Event() {}
    public Long getId(){return id;}
    public String getTitle(){return title;}
    public void setTitle(String v){title=v;}
    public String getDescription(){return description;}
    public void setDescription(String v){description=v;}
    public String getLocation(){return location;}
    public void setLocation(String v){location=v;}
    public LocalDate getEventDate(){return eventDate;}
    public void setEventDate(LocalDate v){eventDate=v;}
    public double getPrice(){return price;}
    public void setPrice(double v){price=v;}
    public int getCapacity(){return capacity;}
    public void setCapacity(int v){capacity=v;}
    public User getOrganizer(){return organizer;}
    public void setOrganizer(User v){organizer=v;}
}
