package com.greenbank.transaction_service.controller;

import com.greenbank.transaction_service.dto.TransactionCreateRequest;
import com.greenbank.transaction_service.dto.TransactionResponse;
import com.greenbank.transaction_service.service.TransactionService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentMatchers;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.NoSuchElementException;

import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(TransactionController.class)
class TransactionControllerTest {

    @Autowired MockMvc mvc;
    @Autowired ObjectMapper objectMapper;

    @MockBean TransactionService service;

    @Test
    void create_returnsCreatedTransaction() throws Exception {
        TransactionCreateRequest req = new TransactionCreateRequest(
                1L, "groceries", "MA", "card", new BigDecimal("120.50"), "MAD"
        );

        TransactionResponse saved = new TransactionResponse(
                10L,
                1L,
                "GROCERIES",
                "MA",
                "CARD",
                new BigDecimal("120.50"),
                "MAD",
                Instant.parse("2025-12-23T06:10:25Z"),
                new BigDecimal("0.241")
        );

        when(service.create(ArgumentMatchers.any(TransactionCreateRequest.class))).thenReturn(saved);

        mvc.perform(post("/api/transactions")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(10))
                .andExpect(jsonPath("$.merchantCategory").value("GROCERIES"));
    }

    @Test
    void create_invalid_returns400() throws Exception {
        // merchantCategory vide + amount=0 => invalide selon TransactionCreateRequest
        String body = """
        {
          "userId": 1,
          "merchantCategory": "",
          "countryCode": "MA",
          "channel": "CARD",
          "amount": 0,
          "currency": "MAD"
        }
        """;

        mvc.perform(post("/api/transactions")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.message").value("Validation failed"))
                .andExpect(jsonPath("$.errors").exists());

        // service.create ne doit jamais être appelé si validation échoue
        verify(service, never()).create(ArgumentMatchers.any(TransactionCreateRequest.class));
    }

    @Test
    void list_returnsTransactions() throws Exception {
        when(service.listByUser(1L)).thenReturn(List.of(
                new TransactionResponse(
                        1L, 1L, "GROCERIES", "MA", "CARD",
                        new BigDecimal("10.00"),
                        "MAD",
                        Instant.parse("2025-12-23T06:10:25Z"),
                        new BigDecimal("0.020")
                )
        ));

        mvc.perform(get("/api/transactions").param("userId", "1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(1));
    }

    @Test
    void get_notFound_returns404() throws Exception {
        when(service.get(999L)).thenThrow(new NoSuchElementException("Transaction not found: 999"));

        mvc.perform(get("/api/transactions/999"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.message").value("Transaction not found: 999"));
    }

    @Test
    void delete_returns204() throws Exception {
        mvc.perform(delete("/api/transactions/1"))
                .andExpect(status().isNoContent());
    }
}
