package com.evently.backend.entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name="bookings")
public class Booking {
    @Id @GeneratedValue(strategy=GenerationType.IDENTITY)
    private Long id;
    private String customerName;
    private String email;
    private int quantity;
    private double totalPrice;
    private LocalDateTime bookingDate;

    @ManyToOne
    private Event event;

    @ManyToOne
    private User user;

    public Booking() {}
    public Long getId(){return id;}
    public String getCustomerName(){return customerName;}
    public void setCustomerName(String v){customerName=v;}
    public String getEmail(){return email;}
    public void setEmail(String v){email=v;}
    public int getQuantity(){return quantity;}
    public void setQuantity(int v){quantity=v;}
    public double getTotalPrice(){return totalPrice;}
    public void setTotalPrice(double v){totalPrice=v;}
    public LocalDateTime getBookingDate(){return bookingDate;}
    public void setBookingDate(LocalDateTime v){bookingDate=v;}
    public Event getEvent(){return event;}
    public void setEvent(Event v){event=v;}
    public User getUser(){return user;}
    public void setUser(User v){user=v;}
}
