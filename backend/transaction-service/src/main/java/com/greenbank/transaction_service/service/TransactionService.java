package com.greenbank.transaction_service.service;

import com.greenbank.transaction_service.dto.TransactionCreateRequest;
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

    public Transaction create(TransactionCreateRequest req) {
        Transaction tx = Transaction.builder()
                .userId(req.userId())
                .merchantCategory(req.merchantCategory().trim().toUpperCase())
                .countryCode(req.countryCode().trim().toUpperCase())
                .channel(req.channel().trim().toUpperCase())
                .amount(req.amount())
                .currency(req.currency().trim().toUpperCase())
                .createdAt(Instant.now())
                .build();
        return repo.save(tx);
    }

    public Transaction get(Long id) {
        return repo.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Transaction not found: " + id));
    }

    public List<Transaction> listByUser(Long userId) {
        return repo.findByUserId(userId);
    }

    public void delete(Long id) {
        repo.deleteById(id);
    }
}
