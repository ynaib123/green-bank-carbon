package com.greenbank.transaction_service.dto;

import jakarta.validation.constraints.*;
import java.math.BigDecimal;

public record TransactionCreateRequest(
        @NotBlank @Size(max = 60) String merchantCategory,
        @NotBlank @Size(max = 2) String countryCode,
        @NotBlank @Size(max = 20) String channel,
        @NotNull @DecimalMin("0.01") BigDecimal amount,
        @NotBlank @Size(max = 3) String currency,
        @Size(max = 80) @Pattern(regexp = "[A-Za-z0-9._:-]+") String clientRequestId
) {}
