package com.greenbank.transaction_service.service;

import com.greenbank.transaction_service.dto.TransactionCreateRequest;
import com.greenbank.transaction_service.dto.TransactionResponse;
import com.greenbank.transaction_service.entity.Transaction;
import com.greenbank.transaction_service.entity.ActivityCategory;
import com.greenbank.transaction_service.repository.ActivityCategoryRepository;
import com.greenbank.transaction_service.repository.TransactionRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.*;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Page;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class TransactionServiceTest {

    @Mock TransactionRepository repo;
    @Mock ActivityCategoryRepository categories;
    @Mock CarbonFactorService carbon;

    @InjectMocks TransactionService service;

    @Test
    void create_shouldNormalizeFields_setCreatedAt_save_andReturnResponse() {
        // given
        when(categories.findById("GROCERIES")).thenReturn(Optional.of(
                ActivityCategory.builder().code("GROCERIES").active(true).build()));
        TransactionCreateRequest req = new TransactionCreateRequest(
                " groceries ",
                " ma ",
                " card ",
                new BigDecimal("120.50"),
                " mad ",
                null
        );

        // carbon factor expected to be called with amount + merchantCategory (normalized in entity)
        when(carbon.computeKg(
                eq(new BigDecimal("120.50")), eq("GROCERIES"), eq("MA"), any()))
                .thenReturn(new BigDecimal("0.241"));

        when(repo.save(any(Transaction.class))).thenAnswer(inv -> {
            Transaction t = inv.getArgument(0);
            t.setId(10L); // simulate DB id
            // keep createdAt as set by service
            return t;
        });

        // when
        TransactionResponse res = service.create(req, 1L);

        // then
        assertThat(res.id()).isEqualTo(10L);
        assertThat(res.userId()).isEqualTo(1L);
        assertThat(res.merchantCategory()).isEqualTo("GROCERIES");
        assertThat(res.countryCode()).isEqualTo("MA");
        assertThat(res.channel()).isEqualTo("CARD");
        assertThat(res.currency()).isEqualTo("MAD");
        assertThat(res.amount()).isEqualByComparingTo("120.50");
        assertThat(res.createdAt()).isNotNull();
        assertThat(res.carbonKg()).isEqualByComparingTo("0.241");

        // verify save got normalized fields and createdAt set
        verify(repo).save(argThat(t ->
                t.getUserId().equals(1L)
                        && "GROCERIES".equals(t.getMerchantCategory())
                        && "MA".equals(t.getCountryCode())
                        && "CARD".equals(t.getChannel())
                        && "MAD".equals(t.getCurrency())
                        && t.getAmount().compareTo(new BigDecimal("120.50")) == 0
                        && t.getCreatedAt() != null
        ));

        // verify carbon called with normalized merchantCategory
        verify(carbon).computeKg(
                eq(new BigDecimal("120.50")), eq("GROCERIES"), eq("MA"), any());
    }

    @Test
    void create_withRepeatedClientRequestId_returnsPreviouslyCreatedActivity() {
        Transaction existing = Transaction.builder()
                .id(41L)
                .userId(1L)
                .merchantCategory("GROCERIES")
                .countryCode("MA")
                .channel("MOBILE")
                .amount(new BigDecimal("120.50"))
                .currency("MAD")
                .clientRequestId("offline-req-41")
                .carbonKgCo2e(new BigDecimal("0.241"))
                .createdAt(Instant.parse("2026-12-15T12:00:00Z"))
                .build();
        when(repo.findByUserIdAndClientRequestId(1L, "offline-req-41"))
                .thenReturn(Optional.of(existing));

        TransactionResponse response = service.create(
                new TransactionCreateRequest(
                        "groceries",
                        "ma",
                        "mobile",
                        new BigDecimal("120.50"),
                        "mad",
                        "offline-req-41"),
                1L);

        assertThat(response.id()).isEqualTo(41L);
        verify(repo, never()).save(any(Transaction.class));
        verifyNoInteractions(carbon, categories);
    }

    @Test
    void create_withReusedClientRequestIdAndDifferentPayload_returnsConflict() {
        Transaction existing = Transaction.builder()
                .id(41L)
                .userId(1L)
                .merchantCategory("GROCERIES")
                .countryCode("MA")
                .channel("MOBILE")
                .amount(new BigDecimal("120.50"))
                .currency("MAD")
                .clientRequestId("offline-req-41")
                .carbonKgCo2e(new BigDecimal("0.241"))
                .createdAt(Instant.parse("2026-12-15T12:00:00Z"))
                .build();
        when(repo.findByUserIdAndClientRequestId(1L, "offline-req-41"))
                .thenReturn(Optional.of(existing));

        assertThatThrownBy(() -> service.create(
                new TransactionCreateRequest(
                        "groceries",
                        "ma",
                        "mobile",
                        new BigDecimal("140.00"),
                        "mad",
                        "offline-req-41"),
                1L))
                .isInstanceOf(org.springframework.web.server.ResponseStatusException.class)
                .hasMessageContaining("autre activité");

        verify(repo, never()).save(any(Transaction.class));
    }

    @Test
    void get_shouldReturnResponse_whenFound() {
        // given
        Transaction t = Transaction.builder()
                .id(5L)
                .userId(1L)
                .merchantCategory("GROCERIES")
                .countryCode("MA")
                .channel("CARD")
                .amount(new BigDecimal("10.00"))
                .currency("MAD")
                .createdAt(Instant.parse("2025-12-23T06:10:25Z"))
                .build();

        t.setCarbonKgCo2e(new BigDecimal("0.020"));
        when(repo.findByIdAndUserId(5L, 1L)).thenReturn(Optional.of(t));
        // when
        TransactionResponse res = service.get(5L, 1L);

        // then
        assertThat(res.id()).isEqualTo(5L);
        assertThat(res.userId()).isEqualTo(1L);
        assertThat(res.carbonKg()).isEqualByComparingTo("0.020");

        verify(repo).findByIdAndUserId(5L, 1L);
        verify(carbon, never()).computeKg(any(), any(), any(), any());
    }

    @Test
void get_shouldThrowNoSuchElementException_whenNotFound() {
    when(repo.findByIdAndUserId(99L, 1L)).thenReturn(Optional.empty());

    assertThatThrownBy(() -> service.get(99L, 1L))
            .isInstanceOf(java.util.NoSuchElementException.class)
            .hasMessageContaining("Transaction not found: 99");

    verify(repo).findByIdAndUserId(99L, 1L);
    verifyNoInteractions(carbon);
}

    @Test
    void listByUser_shouldMapEntitiesToResponses() {
        Transaction t1 = Transaction.builder()
                .id(1L).userId(1L).merchantCategory("GROCERIES")
                .countryCode("MA").channel("CARD")
                .amount(new BigDecimal("10.00")).currency("MAD")
                .carbonKgCo2e(new BigDecimal("0.020"))
                .createdAt(Instant.now())
                .build();

        Transaction t2 = Transaction.builder()
                .id(2L).userId(1L).merchantCategory("TRANSPORT")
                .countryCode("MA").channel("CARD")
                .amount(new BigDecimal("50.00")).currency("MAD")
                .carbonKgCo2e(new BigDecimal("0.500"))
                .createdAt(Instant.now())
                .build();

        when(repo.searchByUserAndFilters(
                eq(1L), eq(""), eq(""), any(PageRequest.class)))
                .thenReturn(new PageImpl<>(List.of(t1, t2)));

        Page<TransactionResponse> list = service.listByUser(
                1L, "", "", PageRequest.of(0, 20));

        assertThat(list.getContent()).hasSize(2);
        assertThat(list.getContent().get(0).id()).isEqualTo(1L);
        assertThat(list.getContent().get(1).id()).isEqualTo(2L);

        verify(repo).searchByUserAndFilters(
                1L, "", "", PageRequest.of(0, 20));
    }

    @Test
    void delete_shouldCallRepositoryDeleteById() {
        when(repo.findByIdAndUserId(7L, 1L)).thenReturn(Optional.of(Transaction.builder().id(7L).build()));
        service.delete(7L, 1L);
        verify(repo).deleteByIdAndUserId(7L, 1L);
        verifyNoInteractions(carbon);
    }
}
