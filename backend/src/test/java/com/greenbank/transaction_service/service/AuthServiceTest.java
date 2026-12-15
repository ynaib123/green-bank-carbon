package com.greenbank.transaction_service.service;

import com.greenbank.transaction_service.dto.LoginRequest;
import com.greenbank.transaction_service.dto.RegisterRequest;
import com.greenbank.transaction_service.entity.AppUser;
import com.greenbank.transaction_service.entity.UserRole;
import com.greenbank.transaction_service.repository.AppUserRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.Spy;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AuthServiceTest {
    @Mock AppUserRepository users;
    @Mock TokenService tokenService;
    @Spy PasswordEncoder passwordEncoder = new BCryptPasswordEncoder();
    @InjectMocks AuthService service;

    @Test
    void register_normalizesEmailHashesPasswordAndAssignsUserRole() {
        when(users.existsByEmailIgnoreCase("student@example.com")).thenReturn(false);
        when(users.save(any(AppUser.class))).thenAnswer(invocation -> {
            AppUser user = invocation.getArgument(0);
            user.setId(42L);
            return user;
        });
        when(tokenService.issueAccessToken(any())).thenReturn("access-token");
        when(tokenService.expiresInSeconds()).thenReturn(3600L);

        var response = service.register(
                new RegisterRequest(" Student@Example.com ", "correct-horse-battery"));

        assertThat(response.user().id()).isEqualTo(42L);
        assertThat(response.user().email()).isEqualTo("student@example.com");
        assertThat(response.user().role()).isEqualTo(UserRole.USER);
        assertThat(response.accessToken()).isEqualTo("access-token");
        verify(users).save(argThat(user ->
                user.getEmail().equals("student@example.com")
                        && passwordEncoder.matches("correct-horse-battery", user.getPasswordHash())
                        && user.getRole() == UserRole.USER));
    }

    @Test
    void register_rejectsDuplicateEmail() {
        when(users.existsByEmailIgnoreCase("student@example.com")).thenReturn(true);

        assertThatThrownBy(() -> service.register(
                new RegisterRequest("student@example.com", "correct-horse-battery")))
                .isInstanceOf(ResponseStatusException.class)
                .hasMessageContaining("409");
        verify(users, never()).save(any());
    }

    @Test
    void login_returnsTokenForValidCredentials() {
        AppUser user = AppUser.builder()
                .id(42L)
                .email("student@example.com")
                .passwordHash(passwordEncoder.encode("correct-horse-battery"))
                .role(UserRole.USER)
                .createdAt(Instant.now())
                .build();
        when(users.findByEmailIgnoreCase("student@example.com")).thenReturn(Optional.of(user));
        when(tokenService.issueAccessToken(user)).thenReturn("access-token");
        when(tokenService.expiresInSeconds()).thenReturn(3600L);

        var response = service.login(
                new LoginRequest("STUDENT@example.com", "correct-horse-battery"));

        assertThat(response.accessToken()).isEqualTo("access-token");
        assertThat(response.user().id()).isEqualTo(42L);
    }

    @Test
    void login_rejectsUnknownEmailAndWrongPassword() {
        when(users.findByEmailIgnoreCase("unknown@example.com")).thenReturn(Optional.empty());
        assertThatThrownBy(() -> service.login(
                new LoginRequest("unknown@example.com", "wrong-password")))
                .isInstanceOf(BadCredentialsException.class);

        AppUser user = AppUser.builder()
                .id(42L)
                .email("student@example.com")
                .passwordHash(passwordEncoder.encode("correct-horse-battery"))
                .role(UserRole.USER)
                .createdAt(Instant.now())
                .build();
        when(users.findByEmailIgnoreCase("student@example.com")).thenReturn(Optional.of(user));
        assertThatThrownBy(() -> service.login(
                new LoginRequest("student@example.com", "wrong-password")))
                .isInstanceOf(BadCredentialsException.class);
        verifyNoInteractions(tokenService);
    }
}
