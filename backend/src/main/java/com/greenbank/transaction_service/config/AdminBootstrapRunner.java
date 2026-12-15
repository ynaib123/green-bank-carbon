package com.greenbank.transaction_service.config;

import com.greenbank.transaction_service.entity.AppUser;
import com.greenbank.transaction_service.entity.UserRole;
import com.greenbank.transaction_service.repository.AppUserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

import java.time.Instant;

@Component
@RequiredArgsConstructor
public class AdminBootstrapRunner implements ApplicationRunner {
    private final AppUserRepository users;
    private final PasswordEncoder passwordEncoder;

    @Value("${app.admin.email:}")
    private String adminEmail;

    @Value("${app.admin.password:}")
    private String adminPassword;

    @Override
    public void run(ApplicationArguments args) {
        if (adminEmail.isBlank() && adminPassword.isBlank()) {
            return;
        }
        if (adminEmail.isBlank() || adminPassword.length() < 10 || adminPassword.length() > 72) {
            throw new IllegalStateException(
                    "Configure both APP_ADMIN_EMAIL and APP_ADMIN_PASSWORD (10-72 characters)");
        }

        String normalizedEmail = adminEmail.trim().toLowerCase(java.util.Locale.ROOT);
        users.findByEmailIgnoreCase(normalizedEmail).ifPresentOrElse(user -> {
            if (user.getRole() != UserRole.ADMIN) {
                user.setRole(UserRole.ADMIN);
                users.save(user);
            }
        }, () -> users.save(AppUser.builder()
                .email(normalizedEmail)
                .passwordHash(passwordEncoder.encode(adminPassword))
                .role(UserRole.ADMIN)
                .createdAt(Instant.now())
                .build()));
    }
}
