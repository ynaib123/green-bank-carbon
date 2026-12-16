package com.greenbank.transaction_service.dto;

import com.greenbank.transaction_service.entity.UserRole;

import java.time.Instant;

public record AdminUserResponse(Long id, String email, UserRole role, Instant createdAt) {}
