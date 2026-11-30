#!/bin/bash
set -e

BASE="src/main/java/com/evently/backend"
STATIC="src/main/resources/static"

mkdir -p "$BASE/entity" "$BASE/repository" "$BASE/controller" "$BASE/config" "$STATIC"

# ================= ENTITIES =================

cat > "$BASE/entity/User.java" <<'EOF'
package com.evently.backend.entity;

import jakarta.persistence.*;

@Entity
@Table(name="users")
public class User {
    @Id @GeneratedValue(strategy=GenerationType.IDENTITY)
    private Long id;
    private String name;
    @Column(unique=true, nullable=false)
    private String email;
    private String password;
    private String role;

    public User() {}
    public Long getId(){return id;}
    public String getName(){return name;}
    public void setName(String v){name=v;}
    public String getEmail(){return email;}
    public void setEmail(String v){email=v;}
    public String getPassword(){return password;}
    public void setPassword(String v){password=v;}
    public String getRole(){return role;}
    public void setRole(String v){role=v;}
}
EOF

cat > "$BASE/entity/Event.java" <<'EOF'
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
EOF

cat > "$BASE/entity/Booking.java" <<'EOF'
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
EOF

cat > "$BASE/entity/Ticket.java" <<'EOF'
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
EOF

# ================= REPOSITORIES =================

cat > "$BASE/repository/UserRepository.java" <<'EOF'
package com.evently.backend.repository;
import com.evently.backend.entity.User;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.Optional;
public interface UserRepository extends JpaRepository<User,Long> {
    Optional<User> findByEmail(String email);
    boolean existsByEmail(String email);
}
EOF

cat > "$BASE/repository/EventRepository.java" <<'EOF'
package com.evently.backend.repository;
import com.evently.backend.entity.Event;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
public interface EventRepository extends JpaRepository<Event,Long> {
    List<Event> findByOrganizer_Id(Long id);
}
EOF

cat > "$BASE/repository/BookingRepository.java" <<'EOF'
package com.evently.backend.repository;
import com.evently.backend.entity.Booking;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.List;
public interface BookingRepository extends JpaRepository<Booking,Long> {
    List<Booking> findByUser_Id(Long id);
    List<Booking> findByEvent_Id(Long id);

    @Query("select coalesce(sum(b.quantity),0) from Booking b where b.event.id=:id")
    Long reservedForEvent(@Param("id") Long id);
}
EOF

cat > "$BASE/repository/TicketRepository.java" <<'EOF'
package com.evently.backend.repository;
import com.evently.backend.entity.Ticket;
import org.springframework.data.jpa.repository.JpaRepository;
public interface TicketRepository extends JpaRepository<Ticket,Long> {
    long countByBooking_Event_Id(Long id);
    long countByBooking_Event_IdAndCheckedInTrue(Long id);
    java.util.List<Ticket> findByBooking_Id(Long id);
}
EOF

# ================= SECURITY / AUTH =================

cat > "$BASE/config/PasswordUtil.java" <<'EOF'
package com.evently.backend.config;

import java.security.SecureRandom;
import java.security.MessageDigest;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.PBEKeySpec;
import java.util.Base64;

public class PasswordUtil {
    public static String hash(String password) {
        try {
            byte[] salt=new byte[16];
            new SecureRandom().nextBytes(salt);
            PBEKeySpec spec=new PBEKeySpec(password.toCharArray(),salt,120000,256);
            byte[] result=SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
                    .generateSecret(spec).getEncoded();
            return Base64.getEncoder().encodeToString(salt)+":"+
                   Base64.getEncoder().encodeToString(result);
        } catch(Exception e){throw new RuntimeException(e);}
    }

    public static boolean verify(String password,String stored) {
        try {
            String[] parts=stored.split(":");
            byte[] salt=Base64.getDecoder().decode(parts[0]);
            byte[] expected=Base64.getDecoder().decode(parts[1]);
            PBEKeySpec spec=new PBEKeySpec(password.toCharArray(),salt,120000,256);
            byte[] actual=SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
                    .generateSecret(spec).getEncoded();
            return MessageDigest.isEqual(expected,actual);
        } catch(Exception e){return false;}
    }
}
EOF

cat > "$BASE/controller/AuthController.java" <<'EOF'
package com.evently.backend.controller;

import com.evently.backend.entity.User;
import com.evently.backend.repository.UserRepository;
import com.evently.backend.config.PasswordUtil;
import org.springframework.web.bind.annotation.*;
import org.springframework.http.*;
import jakarta.servlet.http.HttpSession;
import java.util.Map;

@RestController
@RequestMapping("/api/auth")
public class AuthController {
    private final UserRepository users;
    public AuthController(UserRepository users){this.users=users;}

    @PostMapping("/signup")
    public ResponseEntity<?> signup(@RequestBody Map<String,String> d,HttpSession s){
        String name=d.get("name"), email=d.get("email"),
               password=d.get("password"), role=d.get("role");

        if(name==null || email==null || password==null || role==null ||
           name.isBlank() || email.isBlank() || password.length()<6)
            return ResponseEntity.badRequest().body(Map.of("message","Check all fields. Password must have at least 6 characters."));

        role=role.toUpperCase();
        if(!role.equals("USER") && !role.equals("ORGANIZER"))
            return ResponseEntity.badRequest().body(Map.of("message","Invalid account type"));

        if(users.existsByEmail(email))
            return ResponseEntity.badRequest().body(Map.of("message","Email already exists"));

        User u=new User();
        u.setName(name); u.setEmail(email);
        u.setPassword(PasswordUtil.hash(password)); u.setRole(role);
        users.save(u);
        loginSession(u,s);
        return ResponseEntity.ok(Map.of("role",u.getRole(),"message","Account created"));
    }

    @PostMapping("/login")
    public ResponseEntity<?> login(@RequestBody Map<String,String> d,HttpSession s){
        User u=users.findByEmail(d.get("email")).orElse(null);
        if(u==null || d.get("password")==null ||
           !PasswordUtil.verify(d.get("password"),u.getPassword()))
            return ResponseEntity.status(401).body(Map.of("message","Invalid email or password"));
        loginSession(u,s);
        return ResponseEntity.ok(Map.of("role",u.getRole(),"message","Login successful"));
    }

    private void loginSession(User u,HttpSession s){
        s.setAttribute("userId",u.getId());
        s.setAttribute("userName",u.getName());
        s.setAttribute("userEmail",u.getEmail());
        s.setAttribute("userRole",u.getRole());
    }

    @GetMapping("/me")
    public ResponseEntity<?> me(HttpSession s){
        if(s.getAttribute("userId")==null)
            return ResponseEntity.status(401).body(Map.of("message","Not logged in"));
        return ResponseEntity.ok(Map.of(
            "id",s.getAttribute("userId"),
            "name",s.getAttribute("userName"),
            "email",s.getAttribute("userEmail"),
            "role",s.getAttribute("userRole")));
    }

    @PostMapping("/logout")
    public Map<String,String> logout(HttpSession s){
        s.invalidate();
        return Map.of("message","Logged out");
    }
}
EOF

# ================= EVENTS =================

cat > "$BASE/controller/EventController.java" <<'EOF'
package com.evently.backend.controller;

import com.evently.backend.entity.*;
import com.evently.backend.repository.*;
import org.springframework.web.bind.annotation.*;
import org.springframework.http.*;
import jakarta.servlet.http.HttpSession;
import java.util.*;

@RestController
@RequestMapping("/api/events")
public class EventController {
    private final EventRepository events;
    private final UserRepository users;
    private final BookingRepository bookings;
    private final TicketRepository tickets;

    public EventController(EventRepository e,UserRepository u,BookingRepository b,TicketRepository t){
        events=e; users=u; bookings=b; tickets=t;
    }

    private Long uid(HttpSession s){
        return (Long)s.getAttribute("userId");
    }

    private Map<String,Object> eventData(Event e){
        Map<String,Object> m=new LinkedHashMap<>();
        m.put("id",e.getId()); m.put("title",e.getTitle());
        m.put("description",e.getDescription()); m.put("location",e.getLocation());
        m.put("eventDate",e.getEventDate()); m.put("price",e.getPrice());
        m.put("capacity",e.getCapacity());
        m.put("organizer",e.getOrganizer()==null?"":e.getOrganizer().getName());
        long reserved=bookings.reservedForEvent(e.getId());
        m.put("reserved",reserved);
        m.put("remaining",Math.max(0,e.getCapacity()-reserved));
        return m;
    }

    @GetMapping
    public List<Map<String,Object>> all(){
        return events.findAll().stream().map(this::eventData).toList();
    }

    @GetMapping("/{id}")
    public ResponseEntity<?> one(@PathVariable Long id){
        Event e=events.findById(id).orElse(null);
        if(e==null)return ResponseEntity.notFound().build();
        return ResponseEntity.ok(eventData(e));
    }

    @PostMapping
    public ResponseEntity<?> create(@RequestBody Event e,HttpSession s){
        if(uid(s)==null || !"ORGANIZER".equals(s.getAttribute("userRole")))
            return ResponseEntity.status(403).body(Map.of("message","Organizer account required"));
        if(e.getTitle()==null || e.getTitle().isBlank() || e.getCapacity()<1 || e.getPrice()<0)
            return ResponseEntity.badRequest().body(Map.of("message","Invalid event information"));
        User organizer=users.findById(uid(s)).orElseThrow();
        e.setOrganizer(organizer);
        Event saved=events.save(e);
        return ResponseEntity.ok(eventData(saved));
    }

    @PutMapping("/{id}")
    public ResponseEntity<?> update(@PathVariable Long id,@RequestBody Event data,HttpSession s){
        if(uid(s)==null || !"ORGANIZER".equals(s.getAttribute("userRole")))
            return ResponseEntity.status(403).body(Map.of("message","Organizer account required"));
        Event e=events.findById(id).orElse(null);
        if(e==null)return ResponseEntity.notFound().build();
        if(e.getOrganizer()==null || !e.getOrganizer().getId().equals(uid(s)))
            return ResponseEntity.status(403).body(Map.of("message","Not your event"));
        e.setTitle(data.getTitle()); e.setDescription(data.getDescription());
        e.setLocation(data.getLocation()); e.setEventDate(data.getEventDate());
        e.setPrice(data.getPrice()); e.setCapacity(data.getCapacity());
        return ResponseEntity.ok(eventData(events.save(e)));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<?> delete(@PathVariable Long id,HttpSession s){
        if(uid(s)==null || !"ORGANIZER".equals(s.getAttribute("userRole")))
            return ResponseEntity.status(403).body(Map.of("message","Organizer account required"));
        Event e=events.findById(id).orElse(null);
        if(e==null)return ResponseEntity.notFound().build();
        if(e.getOrganizer()==null || !e.getOrganizer().getId().equals(uid(s)))
            return ResponseEntity.status(403).body(Map.of("message","Not your event"));
        if(!bookings.findByEvent_Id(id).isEmpty())
            return ResponseEntity.badRequest().body(Map.of("message","Cannot delete an event that has bookings"));
        events.delete(e);
        return ResponseEntity.ok(Map.of("message","Event deleted"));
    }

    @GetMapping("/organizer/mine")
    public ResponseEntity<?> mine(HttpSession s){
        if(uid(s)==null || !"ORGANIZER".equals(s.getAttribute("userRole")))
            return ResponseEntity.status(403).body(Map.of("message","Organizer account required"));
        return ResponseEntity.ok(events.findByOrganizer_Id(uid(s)).stream().map(this::eventData).toList());
    }

    @GetMapping("/{id}/dashboard")
    public ResponseEntity<?> dashboard(@PathVariable Long id,HttpSession s){
        if(uid(s)==null || !"ORGANIZER".equals(s.getAttribute("userRole")))
            return ResponseEntity.status(403).body(Map.of("message","Organizer account required"));
        Event e=events.findById(id).orElse(null);
        if(e==null)return ResponseEntity.notFound().build();
        if(e.getOrganizer()==null || !e.getOrganizer().getId().equals(uid(s)))
            return ResponseEntity.status(403).body(Map.of("message","Not your event"));
        long reserved=bookings.reservedForEvent(id);
        long checked=tickets.countByBooking_Event_IdAndCheckedInTrue(id);
        return ResponseEntity.ok(Map.of(
            "capacity",e.getCapacity(),
            "reserved",reserved,
            "remaining",Math.max(0,e.getCapacity()-reserved),
            "attendees",checked,
            "tickets",tickets.countByBooking_Event_Id(id)));
    }
}
EOF

# ================= BOOKINGS =================

cat > "$BASE/controller/BookingController.java" <<'EOF'
package com.evently.backend.controller;

import com.evently.backend.entity.*;
import com.evently.backend.repository.*;
import org.springframework.web.bind.annotation.*;
import org.springframework.http.*;
import org.springframework.transaction.annotation.Transactional;
import jakarta.servlet.http.HttpSession;
import java.time.LocalDateTime;
import java.util.*;

@RestController
@RequestMapping("/api/bookings")
public class BookingController {
    private final BookingRepository bookings;
    private final EventRepository events;
    private final UserRepository users;
    private final TicketRepository tickets;

    public BookingController(BookingRepository b,EventRepository e,UserRepository u,TicketRepository t){
        bookings=b; events=e; users=u; tickets=t;
    }

    @PostMapping
    @Transactional
    public ResponseEntity<?> create(@RequestBody Map<String,Object> d,HttpSession s){
        if(s.getAttribute("userId")==null || !"USER".equals(s.getAttribute("userRole")))
            return ResponseEntity.status(403).body(Map.of("message","Please login as a participant"));

        Long eventId=Long.valueOf(d.get("eventId").toString());
        int quantity=Integer.parseInt(d.get("quantity").toString());
        if(quantity<1 || quantity>10)
            return ResponseEntity.badRequest().body(Map.of("message","Quantity must be between 1 and 10"));

        Event event=events.findById(eventId).orElse(null);
        if(event==null)return ResponseEntity.notFound().build();

        long reserved=bookings.reservedForEvent(eventId);
        if(reserved+quantity>event.getCapacity())
            return ResponseEntity.badRequest().body(Map.of("message","Not enough places available"));

        User user=users.findById((Long)s.getAttribute("userId")).orElseThrow();
        Booking b=new Booking();
        b.setUser(user); b.setEvent(event);
        b.setCustomerName(user.getName()); b.setEmail(user.getEmail());
        b.setQuantity(quantity); b.setTotalPrice(event.getPrice()*quantity);
        b.setBookingDate(LocalDateTime.now());
        bookings.save(b);

        for(int i=0;i<quantity;i++){
            Ticket t=new Ticket();
            t.setToken(UUID.randomUUID().toString());
            t.setBooking(b);
            tickets.save(t);
        }
        return ResponseEntity.ok(Map.of("message","Booking successful","bookingId",b.getId()));
    }

    @GetMapping("/my")
    public ResponseEntity<?> my(HttpSession s){
        if(s.getAttribute("userId")==null || !"USER".equals(s.getAttribute("userRole")))
            return ResponseEntity.status(403).body(Map.of("message","Participant account required"));

        List<Map<String,Object>> result=new ArrayList<>();
        for(Booking b:bookings.findByUser_Id((Long)s.getAttribute("userId"))){
            Map<String,Object> m=new LinkedHashMap<>();
            m.put("id",b.getId()); m.put("event",b.getEvent().getTitle());
            m.put("eventId",b.getEvent().getId()); m.put("quantity",b.getQuantity());
            m.put("totalPrice",b.getTotalPrice()); m.put("bookingDate",b.getBookingDate());
            result.add(m);
        }
        return ResponseEntity.ok(result);
    }

    @GetMapping("/event/{id}")
    public ResponseEntity<?> byEvent(@PathVariable Long id,HttpSession s){
        if(s.getAttribute("userId")==null || !"ORGANIZER".equals(s.getAttribute("userRole")))
            return ResponseEntity.status(403).body(Map.of("message","Organizer account required"));
        Event e=events.findById(id).orElse(null);
        if(e==null)return ResponseEntity.notFound().build();
        if(e.getOrganizer()==null || !e.getOrganizer().getId().equals(s.getAttribute("userId")))
            return ResponseEntity.status(403).body(Map.of("message","Not your event"));

        List<Map<String,Object>> result=new ArrayList<>();
        for(Booking b:bookings.findByEvent_Id(id)){
            result.add(Map.of("id",b.getId(),"customerName",b.getCustomerName(),
                "email",b.getEmail(),"quantity",b.getQuantity(),
                "totalPrice",b.getTotalPrice(),"bookingDate",b.getBookingDate()));
        }
        return ResponseEntity.ok(result);
    }
}
EOF

# ================= TICKETS / CHECK-IN =================

cat > "$BASE/controller/TicketController.java" <<'EOF'
package com.evently.backend.controller;

import com.evently.backend.entity.*;
import com.evently.backend.repository.*;
import org.springframework.web.bind.annotation.*;
import org.springframework.http.*;
import jakarta.servlet.http.HttpSession;
import java.util.*;

@RestController
@RequestMapping("/api/tickets")
public class TicketController {
    private final TicketRepository tickets;
    private final BookingRepository bookings;
    private final EventRepository events;

    public TicketController(TicketRepository t,BookingRepository b,EventRepository e){
        tickets=t; bookings=b; events=e;
    }

    @GetMapping("/booking/{id}")
    public ResponseEntity<?> byBooking(@PathVariable Long id,HttpSession s){
        if(s.getAttribute("userId")==null)return ResponseEntity.status(401).build();
        Booking b=bookings.findById(id).orElse(null);
        if(b==null)return ResponseEntity.notFound().build();

        boolean owner="USER".equals(s.getAttribute("userRole")) &&
            b.getUser()!=null && b.getUser().getId().equals(s.getAttribute("userId"));
        boolean organizer="ORGANIZER".equals(s.getAttribute("userRole")) &&
            b.getEvent().getOrganizer()!=null &&
            b.getEvent().getOrganizer().getId().equals(s.getAttribute("userId"));
        if(!owner && !organizer)return ResponseEntity.status(403).build();

        return ResponseEntity.ok(tickets.findByBooking_Id(id).stream().map(t ->
            Map.of("id",t.getId(),"token",t.getToken(),"checkedIn",t.isCheckedIn())).toList());
    }

    @PostMapping("/{token}/check-in")
    public ResponseEntity<?> checkIn(@PathVariable String token,HttpSession s){
        if(s.getAttribute("userId")==null || !"ORGANIZER".equals(s.getAttribute("userRole")))
            return ResponseEntity.status(403).body(Map.of("message","Organizer account required"));

        Ticket t=tickets.findAll().stream()
            .filter(x->x.getToken().equals(token)).findFirst().orElse(null);
        if(t==null)return ResponseEntity.notFound().build();

        Event e=t.getBooking().getEvent();
        if(e.getOrganizer()==null || !e.getOrganizer().getId().equals(s.getAttribute("userId")))
            return ResponseEntity.status(403).body(Map.of("message","Not your event"));
        if(t.isCheckedIn())
            return ResponseEntity.badRequest().body(Map.of("message","Ticket already checked in"));

        t.setCheckedIn(true);
        tickets.save(t);
        return ResponseEntity.ok(Map.of("message","Check-in successful"));
    }
}
EOF

# ================= SIGNUP PAGE =================

cat > "$STATIC/signup.html" <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Evently | Sign Up</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#17111d;color:white;font-family:Arial;display:grid;place-items:center;min-height:100vh}
.card{background:#251c2d;padding:35px;border-radius:18px;width:min(420px,92%)}
h1{text-align:center;color:#c084fc}input,select,button{width:100%;padding:14px;margin:9px 0;border:0;border-radius:8px}
button{background:#a855f7;color:white;font-weight:bold;cursor:pointer}a{color:#c084fc}#msg{color:#ff9999}
</style></head>
<body><div class="card">
<h1>Create Account</h1>
<form id="form">
<input id="name" placeholder="Full name" required>
<input id="email" type="email" placeholder="Email" required>
<input id="password" type="password" placeholder="Password (minimum 6 characters)" minlength="6" required>
<select id="role" required><option value="">Choose account type</option><option value="USER">Participant</option><option value="ORGANIZER">Organizer</option></select>
<button>Create Account</button>
</form><p id="msg"></p>
<p>Already have an account? <a href="login.html">Login</a></p>
</div>
<script>
form.onsubmit=async e=>{
e.preventDefault();msg.textContent="Creating account...";
try{
const r=await fetch("/api/auth/signup",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({name:name.value,email:email.value,password:password.value,role:role.value})});
const d=await r.json();if(!r.ok)throw Error(d.message||"Signup failed");
location.href=d.role==="ORGANIZER"?"organizer-dashboard.html":"user-dashboard.html";
}catch(err){msg.textContent=err.message;}
};
</script></body></html>
EOF

# ================= LOGIN PAGE =================

cat > "$STATIC/login.html" <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Evently | Login</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#17111d;color:white;font-family:Arial;display:grid;place-items:center;min-height:100vh}
.card{background:#251c2d;padding:35px;border-radius:18px;width:min(420px,92%)}
h1{text-align:center;color:#c084fc}input,button{width:100%;padding:14px;margin:9px 0;border:0;border-radius:8px}
button{background:#a855f7;color:white;font-weight:bold;cursor:pointer}a{color:#c084fc}#msg{color:#ff9999}
</style></head>
<body><div class="card">
<h1>Welcome Back</h1>
<form id="form">
<input id="email" type="email" placeholder="Email" required>
<input id="password" type="password" placeholder="Password" required>
<button>Login</button>
</form><p id="msg"></p>
<p>Don't have an account? <a href="signup.html">Sign up</a></p>
</div>
<script>
form.onsubmit=async e=>{
e.preventDefault();msg.textContent="Logging in...";
try{
const r=await fetch("/api/auth/login",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({email:email.value,password:password.value})});
const d=await r.json();if(!r.ok)throw Error(d.message||"Login failed");
location.href=d.role==="ORGANIZER"?"organizer-dashboard.html":"user-dashboard.html";
}catch(err){msg.textContent=err.message;}
};
</script></body></html>
EOF

# ================= USER DASHBOARD =================

cat > "$STATIC/user-dashboard.html" <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Evently | Participant</title>
<style>
body{margin:0;background:#17111d;color:white;font-family:Arial;padding:25px}
header{display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap}
h1,h2{color:#c084fc}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,1fr));gap:18px}
.card{background:#251c2d;padding:20px;border-radius:14px}
button{background:#a855f7;color:white;padding:10px 16px;border:0;border-radius:8px;cursor:pointer}
input{padding:10px;width:65px;border-radius:7px;border:0}
small{color:#c9b9d4}
</style></head>
<body>
<header><div><h1>Evently</h1><p id="welcome">Participant Dashboard</p></div><button onclick="logout()">Logout</button></header>
<h2>Available Events</h2><div id="events" class="grid"></div>
<h2>My Bookings</h2><div id="bookings" class="grid"></div>
<script>
async function load(){
const me=await fetch("/api/auth/me");
if(!me.ok){location.href="login.html";return;}
const u=await me.json();
if(u.role!=="USER"){location.href="login.html";return;}
welcome.textContent="Welcome, "+u.name;
const er=await fetch("/api/events");const list=await er.json();
events.innerHTML="";
list.forEach(e=>{
const card=document.createElement("div");card.className="card";
card.innerHTML=`<h3>${esc(e.title)}</h3><p>${esc(e.description||"")}</p><p>Location: ${esc(e.location||"")}</p><p>Date: ${e.eventDate||"Not specified"}</p><p>Price: ${e.price} TND</p><p>Available places: ${e.remaining}</p><input type="number" min="1" max="10" value="1" id="q${e.id}"><button id="b${e.id}">Book</button><p id="m${e.id}"></p>`;
events.appendChild(card);
card.querySelector("button").onclick=()=>book(e.id);
});
const br=await fetch("/api/bookings/my");const bs=await br.json();bookings.innerHTML="";
bs.forEach(b=>{
const card=document.createElement("div");card.className="card";
card.innerHTML=`<h3>${esc(b.event)}</h3><p>Booking #${b.id}</p><p>Tickets: ${b.quantity}</p><p>Total: ${b.totalPrice} TND</p><p>Date: ${b.bookingDate}</p><button>Show tickets</button><div></div>`;
card.querySelector("button").onclick=async()=>{
const r=await fetch("/api/tickets/booking/"+b.id);const ts=await r.json();
card.querySelector("div").innerHTML=ts.map(t=>`<p>Ticket: ${esc(t.token)}</p>`).join("");
};
bookings.appendChild(card);
});
}
function esc(v){return String(v??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));}
async function book(id){
const quantity=Number(document.getElementById("q"+id).value);
const m=document.getElementById("m"+id);m.textContent="Processing...";
const r=await fetch("/api/bookings",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({eventId:id,quantity})});
const d=await r.json();m.textContent=d.message||"Booking failed";
if(r.ok)load();
}
async function logout(){await fetch("/api/auth/logout",{method:"POST"});location.href="login.html";}
load();
</script></body></html>
EOF

# ================= ORGANIZER DASHBOARD =================

cat > "$STATIC/organizer-dashboard.html" <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Evently | Organizer</title>
<style>
body{margin:0;background:#17111d;color:white;font-family:Arial;padding:25px}
header{display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap}
h1,h2{color:#c084fc}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,1fr));gap:18px}
.card{background:#251c2d;padding:20px;border-radius:14px}
input,textarea{width:100%;padding:11px;margin:7px 0;border:0;border-radius:7px;box-sizing:border-box}
button{background:#a855f7;color:white;padding:10px 15px;border:0;border-radius:8px;cursor:pointer;margin:4px}
.stats{display:grid;grid-template-columns:repeat(auto-fit,minmax(130px,1fr));gap:10px}
.stat{background:#34263f;padding:15px;border-radius:10px}
</style></head>
<body>
<header><div><h1>Evently Organizer</h1><p id="welcome">Dashboard</p></div><button onclick="logout()">Logout</button></header>

<h2>Create New Event</h2>
<div class="card">
<input id="title" placeholder="Event title">
<textarea id="description" placeholder="Description"></textarea>
<input id="location" placeholder="Location">
<label>Event date</label><input id="eventDate" type="date">
<input id="price" type="number" min="0" step="0.01" placeholder="Ticket price (TND)">
<input id="capacity" type="number" min="1" placeholder="Capacity">
<button onclick="createEvent()">Create Event</button><p id="message"></p>
</div>

<h2>My Events</h2><div id="events" class="grid"></div>
<h2>Selected Event Dashboard</h2>
<div id="stats" class="stats"></div>
<h2>Bookings</h2><div id="bookings" class="grid"></div>

<script>
let selected=null;
async function init(){
const r=await fetch("/api/auth/me");
if(!r.ok){location.href="login.html";return;}
const u=await r.json();
if(u.role!=="ORGANIZER"){location.href="login.html";return;}
welcome.textContent="Welcome, "+u.name;
loadEvents();
}
async function createEvent(){
message.textContent="Creating...";
const data={title:title.value,description:description.value,location:location.value,eventDate:eventDate.value||null,price:Number(price.value),capacity:Number(capacity.value)};
const r=await fetch("/api/events",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify(data)});
const d=await r.json();message.textContent=d.message|| (r.ok?"Event created":"Error");
if(r.ok){title.value="";description.value="";location.value="";eventDate.value="";price.value="";capacity.value="";loadEvents();}
}
async function loadEvents(){
const r=await fetch("/api/events/organizer/mine");if(!r.ok)return;
const es=await r.json();events.innerHTML="";
es.forEach(e=>{
const c=document.createElement("div");c.className="card";
c.innerHTML=`<h3>${esc(e.title)}</h3><p>${esc(e.location)}</p><p>${e.eventDate||""}</p><p>Reserved: ${e.reserved} / ${e.capacity}</p><button>View dashboard</button>`;
c.querySelector("button").onclick=()=>selectEvent(e.id);
events.appendChild(c);
});
}
async function selectEvent(id){
selected=id;
const r=await fetch("/api/events/"+id+"/dashboard");const d=await r.json();
stats.innerHTML="";
[["Capacity",d.capacity],["Reserved tickets",d.reserved],["Remaining places",d.remaining],["Checked-in attendees",d.attendees]].forEach(x=>{
const c=document.createElement("div");c.className="stat";c.innerHTML=`<h3>${x[1]}</h3><p>${x[0]}</p>`;stats.appendChild(c);
});
const br=await fetch("/api/bookings/event/"+id);const bs=await br.json();bookings.innerHTML="";
bs.forEach(b=>{
const c=document.createElement("div");c.className="card";
c.innerHTML=`<h3>${esc(b.customerName)}</h3><p>${esc(b.email)}</p><p>Tickets: ${b.quantity}</p><p>Total: ${b.totalPrice} TND</p>`;
bookings.appendChild(c);
});
}
function esc(v){return String(v??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));}
async function logout(){await fetch("/api/auth/logout",{method:"POST"});location.href="login.html";}
init();
</script></body></html>
EOF

echo "Evently files created successfully."
