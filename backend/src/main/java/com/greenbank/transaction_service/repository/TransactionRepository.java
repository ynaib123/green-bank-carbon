package com.greenbank.transaction_service.repository;

import com.greenbank.transaction_service.entity.Transaction;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.time.Instant;

public interface TransactionRepository extends JpaRepository<Transaction, Long> {
    List<Transaction> findByUserId(Long userId);

    @Query("""
            SELECT t FROM Transaction t
            WHERE t.userId = :userId
              AND (:category = '' OR LOWER(t.merchantCategory) LIKE LOWER(CONCAT('%', :category, '%')))
              AND (:search = ''
                   OR LOWER(t.merchantCategory) LIKE LOWER(CONCAT('%', :search, '%'))
                   OR LOWER(t.countryCode) LIKE LOWER(CONCAT('%', :search, '%'))
                   OR LOWER(t.channel) LIKE LOWER(CONCAT('%', :search, '%'))
                   OR LOWER(t.currency) LIKE LOWER(CONCAT('%', :search, '%')))
            """)
    Page<Transaction> searchByUserAndFilters(
            @Param("userId") Long userId,
            @Param("category") String category,
            @Param("search") String search,
            Pageable pageable);

    Optional<Transaction> findByIdAndUserId(Long id, Long userId);

    Optional<Transaction> findByUserIdAndClientRequestId(Long userId, String clientRequestId);

    void deleteByIdAndUserId(Long id, Long userId);

    List<Transaction> findAllByUserIdAndCreatedAtBetween(
            Long userId, Instant startsAt, Instant endsAt);
}
