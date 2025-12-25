package com.greenbank.transaction_service.service;

import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Map;

@Service
public class CarbonFactorService {

    // kgCO2 par 1 unité monétaire (valeurs DEMO, modifiables)
    private static final Map<String, BigDecimal> FACTORS = Map.of(
            "GROCERIES", new BigDecimal("0.0020"),
            "TRANSPORT", new BigDecimal("0.0040"),
            "ELECTRONICS", new BigDecimal("0.0060"),
            "CLOTHING", new BigDecimal("0.0030"),
            "RESTAURANT", new BigDecimal("0.0035"),
            "DEFAULT", new BigDecimal("0.0025")
    );

    public BigDecimal factorFor(String category) {
        if (category == null || category.isBlank()) return FACTORS.get("DEFAULT");
        return FACTORS.getOrDefault(category.trim().toUpperCase(), FACTORS.get("DEFAULT"));
    }

    // ✅ C'EST CETTE METHODE QUI MANQUE
    public BigDecimal computeKg(BigDecimal amount, String category) {
        if (amount == null) return BigDecimal.ZERO;
        return amount.multiply(factorFor(category)).setScale(4, RoundingMode.HALF_UP);
    }
}
