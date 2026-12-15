package com.greenbank.transaction_service.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

public record CarbonFactorResponse(
        Long id,
        String categoryCode,
        String region,
        BigDecimal kgCo2ePerMad,
        LocalDate effectiveFrom,
        boolean active
) {}
