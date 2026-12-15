package com.greenbank.transaction_service.dto;

import java.math.BigDecimal;

public record ChallengeProgressResponse(
        Long challengeId,
        String title,
        BigDecimal targetKgCo2e,
        BigDecimal currentKgCo2e,
        boolean withinTarget
) {}
