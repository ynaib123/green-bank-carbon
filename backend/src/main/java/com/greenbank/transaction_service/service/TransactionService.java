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
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.util.List;
import java.util.NoSuchElementException;
import java.util.Optional;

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
        String clientRequestId = req.clientRequestId() == null
                ? null
                : req.clientRequestId().trim();
        if (clientRequestId != null) {
            Optional<Transaction> existing =
                    repo.findByUserIdAndClientRequestId(userId, clientRequestId);
            if (existing.isPresent()) {
                Transaction transaction = existing.get();
                if (!sameRequest(transaction, req)) {
                    throw new ResponseStatusException(
                            HttpStatus.CONFLICT,
                            "L’identifiant client est déjà associé à une autre activité.");
                }
                return toResponse(transaction);
            }
        }

        requireActiveCategory(req.merchantCategory());
        Transaction tx = Transaction.builder()
                .userId(userId)
                .merchantCategory(req.merchantCategory().trim().toUpperCase())
                .countryCode(req.countryCode().trim().toUpperCase())
                .channel(req.channel().trim().toUpperCase())
                .amount(req.amount())
                .currency(req.currency().trim().toUpperCase())
                .clientRequestId(clientRequestId)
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

    public Page<TransactionResponse> listByUser(
            Long userId, String category, String search, Pageable pageable) {
        return repo.searchByUserAndFilters(
                        userId,
                        category == null ? "" : category.trim(),
                        search == null ? "" : search.trim(),
                        pageable)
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

    private boolean sameRequest(Transaction transaction, TransactionCreateRequest request) {
        return transaction.getMerchantCategory().equalsIgnoreCase(request.merchantCategory().trim())
                && transaction.getCountryCode().equalsIgnoreCase(request.countryCode().trim())
                && transaction.getChannel().equalsIgnoreCase(request.channel().trim())
                && transaction.getAmount().compareTo(request.amount()) == 0
                && transaction.getCurrency().equalsIgnoreCase(request.currency().trim());
    }

    private void requireActiveCategory(String categoryCode) {
        categories.findById(categoryCode.trim().toUpperCase())
                .filter(com.greenbank.transaction_service.entity.ActivityCategory::isActive)
                .orElseThrow(() -> new NoSuchElementException("Active category not found: " + categoryCode));
    }
}
