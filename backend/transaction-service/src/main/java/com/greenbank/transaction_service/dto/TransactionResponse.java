package com.greenbank.transaction_service.dto;

import java.math.BigDecimal;
import java.time.Instant;

public record TransactionResponse(
        Long id,
        Long userId,
        String merchantCategory,
        String countryCode,
        String channel,
        BigDecimal amount,
        String currency,
        Instant createdAt,
        BigDecimal carbonKg
) {}
