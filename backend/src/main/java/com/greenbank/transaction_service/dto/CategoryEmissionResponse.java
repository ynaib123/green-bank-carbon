package com.greenbank.transaction_service.dto;

import java.math.BigDecimal;

public record CategoryEmissionResponse(String category, BigDecimal carbonKgCo2e) {}
