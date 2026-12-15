package com.greenbank.transaction_service.repository;

import com.greenbank.transaction_service.entity.Transaction;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.util.List;
import java.util.Optional;
import java.time.Instant;

public interface TransactionRepository extends JpaRepository<Transaction, Long> {
    List<Transaction> findByUserId(Long userId);

    Page<Transaction> findByUserIdAndMerchantCategoryContainingIgnoreCase(
            Long userId, String category, Pageable pageable);

    Optional<Transaction> findByIdAndUserId(Long id, Long userId);

    void deleteByIdAndUserId(Long id, Long userId);

    List<Transaction> findAllByUserIdAndCreatedAtBetween(
            Long userId, Instant startsAt, Instant endsAt);
}
