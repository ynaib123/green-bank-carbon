package com.greenbank.transaction_service.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record ActivityCategoryRequest(
        @NotBlank @Pattern(regexp = "[A-Z][A-Z0-9_]{1,59}") String code,
        @NotBlank @Size(max = 100) String displayName,
        boolean active
) {}
