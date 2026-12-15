package com.greenbank.transaction_service.dto;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

public record DashboardResponse(
        LocalDate from,
        LocalDate to,
        BigDecimal totalCarbonKgCo2e,
        int activityCount,
        List<CategoryEmissionResponse> byCategory
) {}
