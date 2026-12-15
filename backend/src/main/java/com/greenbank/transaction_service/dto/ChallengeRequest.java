package com.greenbank.transaction_service.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.LocalDate;

public record ChallengeRequest(
        @NotBlank @Size(max = 100) String title,
        @Size(max = 1000) String description,
        @NotNull @DecimalMin("0.001") BigDecimal targetKgCo2e,
        @NotNull LocalDate startsOn,
        @NotNull LocalDate endsOn,
        boolean active
) {}
