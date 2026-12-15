package com.greenbank.transaction_service.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

public record ChallengeResponse(
        Long id,
        String title,
        String description,
        BigDecimal targetKgCo2e,
        LocalDate startsOn,
        LocalDate endsOn,
        boolean active
) {}
