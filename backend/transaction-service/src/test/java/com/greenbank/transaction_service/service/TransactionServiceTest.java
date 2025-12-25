package com.greenbank.transaction_service.service;

import com.greenbank.transaction_service.dto.TransactionCreateRequest;
import com.greenbank.transaction_service.dto.TransactionResponse;
import com.greenbank.transaction_service.entity.Transaction;
import com.greenbank.transaction_service.repository.TransactionRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.*;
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
    @Mock CarbonFactorService carbon;

    @InjectMocks TransactionService service;

    @Test
    void create_shouldNormalizeFields_setCreatedAt_save_andReturnResponse() {
        // given
        TransactionCreateRequest req = new TransactionCreateRequest(
                1L,
                " groceries ",
                " ma ",
                " card ",
                new BigDecimal("120.50"),
                " mad "
        );

        // carbon factor expected to be called with amount + merchantCategory (normalized in entity)
        when(carbon.computeKg(new BigDecimal("120.50"), "GROCERIES"))
                .thenReturn(new BigDecimal("0.241"));

        when(repo.save(any(Transaction.class))).thenAnswer(inv -> {
            Transaction t = inv.getArgument(0);
            t.setId(10L); // simulate DB id
            // keep createdAt as set by service
            return t;
        });

        // when
        TransactionResponse res = service.create(req);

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
        verify(carbon).computeKg(new BigDecimal("120.50"), "GROCERIES");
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

        when(repo.findById(5L)).thenReturn(Optional.of(t));
        when(carbon.computeKg(new BigDecimal("10.00"), "GROCERIES"))
                .thenReturn(new BigDecimal("0.020"));

        // when
        TransactionResponse res = service.get(5L);

        // then
        assertThat(res.id()).isEqualTo(5L);
        assertThat(res.userId()).isEqualTo(1L);
        assertThat(res.carbonKg()).isEqualByComparingTo("0.020");

        verify(repo).findById(5L);
        verify(carbon).computeKg(new BigDecimal("10.00"), "GROCERIES");
    }

    @Test
void get_shouldThrowNoSuchElementException_whenNotFound() {
    when(repo.findById(99L)).thenReturn(Optional.empty());

    assertThatThrownBy(() -> service.get(99L))
            .isInstanceOf(java.util.NoSuchElementException.class)
            .hasMessageContaining("Transaction not found: 99");

    verify(repo).findById(99L);
    verifyNoInteractions(carbon);
}

    @Test
    void listByUser_shouldMapEntitiesToResponses() {
        Transaction t1 = Transaction.builder()
                .id(1L).userId(1L).merchantCategory("GROCERIES")
                .countryCode("MA").channel("CARD")
                .amount(new BigDecimal("10.00")).currency("MAD")
                .createdAt(Instant.now())
                .build();

        Transaction t2 = Transaction.builder()
                .id(2L).userId(1L).merchantCategory("FUEL")
                .countryCode("MA").channel("CARD")
                .amount(new BigDecimal("50.00")).currency("MAD")
                .createdAt(Instant.now())
                .build();

        when(repo.findByUserId(1L)).thenReturn(List.of(t1, t2));
        when(carbon.computeKg(new BigDecimal("10.00"), "GROCERIES")).thenReturn(new BigDecimal("0.020"));
        when(carbon.computeKg(new BigDecimal("50.00"), "FUEL")).thenReturn(new BigDecimal("0.500"));

        List<TransactionResponse> list = service.listByUser(1L);

        assertThat(list).hasSize(2);
        assertThat(list.get(0).id()).isEqualTo(1L);
        assertThat(list.get(1).id()).isEqualTo(2L);

        verify(repo).findByUserId(1L);
    }

    @Test
    void delete_shouldCallRepositoryDeleteById() {
        service.delete(7L);
        verify(repo).deleteById(7L);
        verifyNoInteractions(carbon);
    }
}
