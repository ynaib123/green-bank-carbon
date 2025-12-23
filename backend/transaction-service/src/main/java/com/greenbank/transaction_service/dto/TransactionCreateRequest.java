package com.greenbank.transaction_service.dto;

import jakarta.validation.constraints.*;
import java.math.BigDecimal;

public record TransactionCreateRequest(
        @NotNull Long userId,
        @NotBlank @Size(max = 60) String merchantCategory,
        @NotBlank @Size(max = 2) String countryCode,
        @NotBlank @Size(max = 20) String channel,
        @NotNull @DecimalMin("0.01") BigDecimal amount,
        @NotBlank @Size(max = 3) String currency
) {}
