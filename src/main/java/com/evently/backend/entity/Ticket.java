package com.evently.backend.entity;

import jakarta.persistence.*;

@Entity
@Table(name="tickets")
public class Ticket {
    @Id @GeneratedValue(strategy=GenerationType.IDENTITY)
    private Long id;
    @Column(unique=true)
    private String token;
    private boolean checkedIn=false;

    @ManyToOne
    private Booking booking;

    public Ticket() {}
    public Long getId(){return id;}
    public String getToken(){return token;}
    public void setToken(String v){token=v;}
    public boolean isCheckedIn(){return checkedIn;}
    public void setCheckedIn(boolean v){checkedIn=v;}
    public Booking getBooking(){return booking;}
    public void setBooking(Booking v){booking=v;}
}
