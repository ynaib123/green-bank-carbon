package com.greenbank.transaction_service.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

import java.math.BigDecimal;
import java.time.LocalDate;

public record CarbonFactorRequest(
        @NotBlank String categoryCode,
        @NotBlank @Pattern(regexp = "[A-Z]{2}") String region,
        @NotNull @DecimalMin("0.000001") BigDecimal kgCo2ePerMad,
        @NotNull LocalDate effectiveFrom,
        boolean active
) {}
