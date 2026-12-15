package com.greenbank.transaction_service.service;

import com.greenbank.transaction_service.dto.TransactionCreateRequest;
import com.greenbank.transaction_service.dto.TransactionResponse;
import com.greenbank.transaction_service.entity.Transaction;
import com.greenbank.transaction_service.repository.ActivityCategoryRepository;
import com.greenbank.transaction_service.repository.TransactionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.List;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class TransactionService {
    private final TransactionRepository repo;
    private final CarbonFactorService carbon;
    private final ActivityCategoryRepository categories;

    private TransactionResponse toResponse(Transaction t) {
        return new TransactionResponse(
                t.getId(),
                t.getUserId(),
                t.getMerchantCategory(),
                t.getCountryCode(),
                t.getChannel(),
                t.getAmount(),
                t.getCurrency(),
                t.getCreatedAt(),
                t.getCarbonKgCo2e() == null
                        ? computeCarbon(t)
                        : t.getCarbonKgCo2e()
        );
    }

    public TransactionResponse create(TransactionCreateRequest req, Long userId) {
        requireActiveCategory(req.merchantCategory());
        Transaction tx = Transaction.builder()
                .userId(userId)
                .merchantCategory(req.merchantCategory().trim().toUpperCase())
                .countryCode(req.countryCode().trim().toUpperCase())
                .channel(req.channel().trim().toUpperCase())
                .amount(req.amount())
                .currency(req.currency().trim().toUpperCase())
                .createdAt(Instant.now())
                .build();
        tx.setCarbonKgCo2e(computeCarbon(tx));

        return toResponse(repo.save(tx));
    }

    public TransactionResponse get(Long id, Long userId) {
        Transaction transaction = repo.findByIdAndUserId(id, userId)
                .orElseThrow(() -> new NoSuchElementException("Transaction not found: " + id));
        return toResponse(transaction);
    }

    public Page<TransactionResponse> listByUser(Long userId, String category, Pageable pageable) {
        return repo.findByUserIdAndMerchantCategoryContainingIgnoreCase(
                        userId, category == null ? "" : category.trim(), pageable)
                .map(this::toResponse);
    }

    public TransactionResponse update(Long id, Long userId, TransactionCreateRequest req) {
        requireActiveCategory(req.merchantCategory());
        Transaction transaction = repo.findByIdAndUserId(id, userId)
                .orElseThrow(() -> new NoSuchElementException("Transaction not found: " + id));
        transaction.setMerchantCategory(req.merchantCategory().trim().toUpperCase());
        transaction.setCountryCode(req.countryCode().trim().toUpperCase());
        transaction.setChannel(req.channel().trim().toUpperCase());
        transaction.setAmount(req.amount());
        transaction.setCurrency(req.currency().trim().toUpperCase());
        transaction.setCarbonKgCo2e(computeCarbon(transaction));
        return toResponse(repo.save(transaction));
    }

    @Transactional
    public void delete(Long id, Long userId) {
        if (repo.findByIdAndUserId(id, userId).isEmpty()) {
            throw new NoSuchElementException("Transaction not found: " + id);
        }
        repo.deleteByIdAndUserId(id, userId);
    }

    private java.math.BigDecimal computeCarbon(Transaction transaction) {
        return carbon.computeKg(
                transaction.getAmount(),
                transaction.getMerchantCategory(),
                transaction.getCountryCode(),
                transaction.getCreatedAt().atZone(java.time.ZoneOffset.UTC).toLocalDate());
    }

    private void requireActiveCategory(String categoryCode) {
        categories.findById(categoryCode.trim().toUpperCase())
                .filter(com.greenbank.transaction_service.entity.ActivityCategory::isActive)
                .orElseThrow(() -> new NoSuchElementException("Active category not found: " + categoryCode));
    }
}
