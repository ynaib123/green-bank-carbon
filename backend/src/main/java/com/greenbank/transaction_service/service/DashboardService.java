package com.greenbank.transaction_service.service;

import com.greenbank.transaction_service.dto.*;
import com.greenbank.transaction_service.entity.Transaction;
import com.greenbank.transaction_service.repository.TransactionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.*;
import java.util.Map;
import java.util.TreeMap;

@Service
@RequiredArgsConstructor
public class DashboardService {
    private final TransactionRepository transactions;
    private final CarbonFactorService carbon;

    public DashboardResponse summarize(Long userId, LocalDate from, LocalDate to) {
        if (to.isBefore(from)) {
            throw new IllegalArgumentException("The end date must be on or after the start date");
        }
        Instant start = from.atStartOfDay().toInstant(ZoneOffset.UTC);
        Instant end = to.plusDays(1).atStartOfDay().toInstant(ZoneOffset.UTC).minusNanos(1);
        var records = transactions.findAllByUserIdAndCreatedAtBetween(userId, start, end);
        Map<String, BigDecimal> byCategory = new TreeMap<>();
        BigDecimal total = BigDecimal.ZERO;
        for (Transaction transaction : records) {
            BigDecimal emissions = transaction.getCarbonKgCo2e();
            if (emissions == null) {
                emissions = carbon.computeKg(
                        transaction.getAmount(),
                        transaction.getMerchantCategory(),
                        transaction.getCountryCode(),
                        transaction.getCreatedAt().atZone(ZoneOffset.UTC).toLocalDate());
            }
            total = total.add(emissions);
            byCategory.merge(transaction.getMerchantCategory(), emissions, BigDecimal::add);
        }
        return new DashboardResponse(
                from,
                to,
                total.setScale(4, java.math.RoundingMode.HALF_UP),
                records.size(),
                byCategory.entrySet().stream()
                        .map(entry -> new CategoryEmissionResponse(
                                entry.getKey(),
                                entry.getValue().setScale(4, java.math.RoundingMode.HALF_UP)))
                        .toList());
    }

    public DashboardResponse currentMonth(Long userId) {
        LocalDate today = LocalDate.now(ZoneOffset.UTC);
        return summarize(userId, today.withDayOfMonth(1), today);
    }
}
