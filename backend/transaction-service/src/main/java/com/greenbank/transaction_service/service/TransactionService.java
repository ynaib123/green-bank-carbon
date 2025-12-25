package com.greenbank.transaction_service.service;

import com.greenbank.transaction_service.dto.TransactionCreateRequest;
import com.greenbank.transaction_service.dto.TransactionResponse;
import com.greenbank.transaction_service.entity.Transaction;
import com.greenbank.transaction_service.repository.TransactionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.List;

@Service
@RequiredArgsConstructor
public class TransactionService {
    private final TransactionRepository repo;
    private final CarbonFactorService carbon;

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
                carbon.computeKg(t.getAmount(), t.getMerchantCategory())
        );
    }

    public TransactionResponse create(TransactionCreateRequest req) {
        Transaction tx = Transaction.builder()
                .userId(req.userId())
                .merchantCategory(req.merchantCategory().trim().toUpperCase())
                .countryCode(req.countryCode().trim().toUpperCase())
                .channel(req.channel().trim().toUpperCase())
                .amount(req.amount())
                .currency(req.currency().trim().toUpperCase())
                .createdAt(Instant.now())
                .build();

        return toResponse(repo.save(tx));
    }

    public TransactionResponse get(Long id) {
    Transaction t = repo.findById(id)
            .orElseThrow(() -> new java.util.NoSuchElementException("Transaction not found: " + id));
    return toResponse(t);
}


    public List<TransactionResponse> listByUser(Long userId) {
        return repo.findByUserId(userId).stream().map(this::toResponse).toList();
    }

    public void delete(Long id) {
        repo.deleteById(id);
    }
}
