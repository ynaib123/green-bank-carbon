package com.greenbank.transaction_service.controller;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.greenbank.transaction_service.config.SecurityConfiguration;
import com.greenbank.transaction_service.dto.TransactionCreateRequest;
import com.greenbank.transaction_service.dto.TransactionResponse;
import com.greenbank.transaction_service.service.TransactionService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.http.MediaType;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.NoSuchElementException;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(TransactionController.class)
@Import(SecurityConfiguration.class)
@TestPropertySource(properties = "app.jwt.secret=test-secret-key-which-is-long-enough-32")
class TransactionControllerTest {
    @Autowired MockMvc mvc;
    @Autowired ObjectMapper objectMapper;
    @MockBean TransactionService service;

    @Test
    void create_usesAuthenticatedUserAndReturnsCreatedTransaction() throws Exception {
        TransactionCreateRequest request = new TransactionCreateRequest(
                "groceries", "MA", "mobile", new BigDecimal("120.50"), "MAD", null);
        TransactionResponse saved = response(10L, 7L, "GROCERIES", "120.50", "0.241");
        when(service.create(any(TransactionCreateRequest.class), org.mockito.ArgumentMatchers.eq(7L)))
                .thenReturn(saved);

        mvc.perform(post("/api/transactions")
                        .with(jwt().jwt(token -> token.subject("7")))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(10))
                .andExpect(jsonPath("$.userId").value(7))
                .andExpect(jsonPath("$.merchantCategory").value("GROCERIES"));
    }

    @Test
    void create_invalid_returns400WithoutCallingService() throws Exception {
        String body = """
                {
                  "merchantCategory": "",
                  "countryCode": "MA",
                  "channel": "MOBILE",
                  "amount": 0,
                  "currency": "MAD"
                }
                """;

        mvc.perform(post("/api/transactions")
                        .with(jwt().jwt(token -> token.subject("7")))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.message").value("Validation failed"))
                .andExpect(jsonPath("$.errors").exists());
        verify(service, never()).create(any(TransactionCreateRequest.class), any());
    }

    @Test
    void list_returnsOnlyAuthenticatedUsersPage() throws Exception {
        when(service.listByUser(7L, "", "", PageRequest.of(
                0, 20, Sort.by(Sort.Direction.DESC, "createdAt"))))
                .thenReturn(new PageImpl<>(List.of(response(1L, 7L, "GROCERIES", "10.00", "0.020"))));

        mvc.perform(get("/api/transactions")
                        .with(jwt().jwt(token -> token.subject("7"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.content[0].id").value(1))
                .andExpect(jsonPath("$.content[0].userId").value(7));
    }

    @Test
    void list_appliesCategoryAndTextSearchToAuthenticatedUser() throws Exception {
        when(service.listByUser(7L, "TRANSPORT", "train", PageRequest.of(
                1, 10, Sort.by(Sort.Direction.ASC, "amount"))))
                .thenReturn(new PageImpl<>(List.of(response(2L, 7L, "TRANSPORT", "12.00", "0.024"))));

        mvc.perform(get("/api/transactions")
                        .with(jwt().jwt(token -> token.subject("7")))
                        .param("category", "TRANSPORT")
                        .param("search", "train")
                        .param("page", "1")
                        .param("size", "10")
                        .param("sortBy", "amount")
                        .param("direction", "ASC"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.content[0].id").value(2));
    }

    @Test
    void list_rejectsSearchLongerThan100Characters() throws Exception {
        mvc.perform(get("/api/transactions")
                        .with(jwt().jwt(token -> token.subject("7")))
                        .param("search", "a".repeat(101)))
                .andExpect(status().isBadRequest());
    }

    @Test
    void list_rejectsUnsupportedSortFields() throws Exception {
        mvc.perform(get("/api/transactions")
                        .with(jwt().jwt(token -> token.subject("7")))
                        .param("sortBy", "email"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void protectedEndpoints_rejectRequestsWithoutToken() throws Exception {
        mvc.perform(get("/api/transactions"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void cors_preflightAllowsLocalFlutterWebOrigin() throws Exception {
        mvc.perform(options("/api/auth/login")
                        .header("Origin", "http://localhost:59885")
                        .header("Access-Control-Request-Method", "POST")
                        .header("Access-Control-Request-Headers", "content-type"))
                .andExpect(status().isOk())
                .andExpect(header().string("Access-Control-Allow-Origin", "http://localhost:59885"))
                .andExpect(header().exists("Access-Control-Allow-Methods"))
                .andExpect(header().exists("Access-Control-Allow-Headers"));
    }

    @Test
    void cors_preflightRejectsUntrustedOrigin() throws Exception {
        mvc.perform(options("/api/auth/login")
                        .header("Origin", "https://untrusted.example")
                        .header("Access-Control-Request-Method", "POST"))
                .andExpect(status().isForbidden());
    }

    @Test
    void get_notFound_returns404() throws Exception {
        when(service.get(999L, 7L)).thenThrow(new NoSuchElementException("Transaction not found: 999"));
        mvc.perform(get("/api/transactions/999")
                        .with(jwt().jwt(token -> token.subject("7"))))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.message").value("Transaction not found: 999"));
    }

    @Test
    void delete_returns204() throws Exception {
        mvc.perform(delete("/api/transactions/1")
                        .with(jwt().jwt(token -> token.subject("7"))))
                .andExpect(status().isNoContent());
        verify(service).delete(1L, 7L);
    }

    private TransactionResponse response(
            Long id, Long userId, String category, String amount, String carbonKg) {
        return new TransactionResponse(
                id, userId, category, "MA", "MOBILE",
                new BigDecimal(amount), "MAD", Instant.parse("2026-12-15T12:00:00Z"),
                new BigDecimal(carbonKg));
    }

}
