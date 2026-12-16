package com.greenbank.transaction_service.controller;

import com.greenbank.transaction_service.dto.AdminUserResponse;
import com.greenbank.transaction_service.repository.AppUserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Sort;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/admin/users")
@RequiredArgsConstructor
@PreAuthorize("hasRole('ADMIN')")
public class AdminUserController {
    private final AppUserRepository users;

    @GetMapping
    public List<AdminUserResponse> listUsers() {
        return users.findAll(Sort.by(Sort.Direction.DESC, "createdAt")).stream()
                .map(user -> new AdminUserResponse(
                        user.getId(),
                        user.getEmail(),
                        user.getRole(),
                        user.getCreatedAt()))
                .toList();
    }
}
