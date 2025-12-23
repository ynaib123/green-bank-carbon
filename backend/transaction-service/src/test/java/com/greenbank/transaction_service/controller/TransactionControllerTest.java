package com.greenbank.transaction_service.controller;

import com.greenbank.transaction_service.dto.TransactionCreateRequest;
import com.greenbank.transaction_service.entity.Transaction;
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

        Transaction saved = Transaction.builder()
                .id(10L).userId(1L)
                .merchantCategory("GROCERIES")
                .countryCode("MA")
                .channel("CARD")
                .amount(new BigDecimal("120.50"))
                .currency("MAD")
                .createdAt(Instant.now())
                .build();

        when(service.create(ArgumentMatchers.any(TransactionCreateRequest.class))).thenReturn(saved);

        mvc.perform(post("/api/transactions")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(10))
                .andExpect(jsonPath("$.merchantCategory").value("GROCERIES"));
    }

    @Test
    void list_returnsTransactions() throws Exception {
        when(service.listByUser(1L)).thenReturn(List.of(
                Transaction.builder().id(1L).userId(1L).merchantCategory("GROCERIES")
                        .countryCode("MA").channel("CARD").amount(new BigDecimal("10.00"))
                        .currency("MAD").createdAt(Instant.now()).build()
        ));

        mvc.perform(get("/api/transactions").param("userId", "1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(1));
    }
}
