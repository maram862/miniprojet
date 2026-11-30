package com.evently.backend.controller;

import com.evently.backend.entity.User;
import com.evently.backend.repository.UserRepository;
import com.evently.backend.config.PasswordUtil;
import com.evently.backend.dto.LoginRequest;
import com.evently.backend.dto.SignupRequest;
import jakarta.servlet.http.HttpSession;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/auth")
public class AuthController {
    private final UserRepository users;
    public AuthController(UserRepository users) {
        this.users = users;
    }

    @PostMapping("/signup")
    public ResponseEntity<?> signup(@Valid @RequestBody SignupRequest request,
            HttpServletRequest servletRequest, HttpSession session) {
        String email = request.email().trim().toLowerCase(java.util.Locale.ROOT);
        if (users.existsByEmailIgnoreCase(email)) {
            return ResponseEntity.status(HttpStatus.CONFLICT)
                    .body(Map.of("message", "An account with this email already exists."));
        }

        User user = new User();
        user.setName(request.name().trim());
        user.setEmail(email);
        user.setPassword(PasswordUtil.hash(request.password()));
        user.setRole(request.role().toUpperCase(java.util.Locale.ROOT));
        users.save(user);
        loginSession(user, servletRequest, session);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(Map.of("role", user.getRole(), "message", "Account created."));
    }

    @PostMapping("/login")
    public ResponseEntity<?> login(@Valid @RequestBody LoginRequest request,
            HttpServletRequest servletRequest, HttpSession session) {
        User user = users.findByEmailIgnoreCase(request.email().trim().toLowerCase(java.util.Locale.ROOT))
                .orElse(null);
        if (user == null || !PasswordUtil.verify(request.password(), user.getPassword())) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Invalid email or password."));
        }
        loginSession(user, servletRequest, session);
        return ResponseEntity.ok(Map.of("role", user.getRole(), "message", "Login successful."));
    }

    private void loginSession(User user, HttpServletRequest servletRequest, HttpSession session) {
        servletRequest.changeSessionId();
        session.setAttribute("userId", user.getId());
        session.setAttribute("userName", user.getName());
        session.setAttribute("userEmail", user.getEmail());
        session.setAttribute("userRole", user.getRole());
    }

    @GetMapping("/me")
    public ResponseEntity<?> me(HttpSession session) {
        if (session.getAttribute("userId") == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Not logged in."));
        }
        return ResponseEntity.ok(Map.of(
                "id", session.getAttribute("userId"),
                "name", session.getAttribute("userName"),
                "email", session.getAttribute("userEmail"),
                "role", session.getAttribute("userRole")));
    }

    @PostMapping("/logout")
    public Map<String, String> logout(HttpSession session) {
        session.invalidate();
        return Map.of("message", "Logged out.");
    }
}
