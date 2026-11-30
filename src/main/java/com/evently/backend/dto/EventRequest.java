package com.evently.backend.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;

public record EventRequest(
        @NotBlank @Size(max = 180) String title,
        @Size(max = 2000) String description,
        @NotBlank @Size(max = 255) String location,
        @NotNull LocalDate eventDate,
        @DecimalMin("0.0") double price,
        @Min(1) int capacity) {
}
