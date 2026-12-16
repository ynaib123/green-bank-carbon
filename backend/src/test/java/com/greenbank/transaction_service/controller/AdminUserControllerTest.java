package com.greenbank.transaction_service.controller;

import com.greenbank.transaction_service.config.SecurityConfiguration;
import com.greenbank.transaction_service.entity.AppUser;
import com.greenbank.transaction_service.entity.UserRole;
import com.greenbank.transaction_service.repository.AppUserRepository;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.Sort;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;

import java.time.Instant;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(AdminUserController.class)
@Import(SecurityConfiguration.class)
@TestPropertySource(properties = "app.jwt.secret=test-secret-key-which-is-long-enough-32")
class AdminUserControllerTest {
    @Autowired MockMvc mvc;
    @MockBean AppUserRepository users;

    @Test
    void listUsers_requiresAdministratorRole() throws Exception {
        mvc.perform(get("/api/admin/users")
                        .with(jwt().authorities(
                                new org.springframework.security.core.authority.SimpleGrantedAuthority(
                                        "ROLE_USER"))))
                .andExpect(status().isForbidden());
    }

    @Test
    void listUsers_returnsSafeUserFieldsForAdministrator() throws Exception {
        when(users.findAll(any(Sort.class))).thenReturn(List.of(AppUser.builder()
                .id(7L)
                .email("student@example.com")
                .passwordHash("must-not-be-returned")
                .role(UserRole.USER)
                .createdAt(Instant.parse("2026-12-15T12:00:00Z"))
                .build()));

        mvc.perform(get("/api/admin/users")
                        .with(jwt().authorities(
                                new org.springframework.security.core.authority.SimpleGrantedAuthority(
                                        "ROLE_ADMIN"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(7))
                .andExpect(jsonPath("$[0].email").value("student@example.com"))
                .andExpect(jsonPath("$[0].role").value("USER"))
                .andExpect(jsonPath("$[0].passwordHash").doesNotExist());

        verify(users).findAll(any(Sort.class));
    }
}
