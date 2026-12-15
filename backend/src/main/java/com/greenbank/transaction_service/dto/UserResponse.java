package com.greenbank.transaction_service.dto;

import com.greenbank.transaction_service.entity.UserRole;

public record UserResponse(Long id, String email, UserRole role) {}
