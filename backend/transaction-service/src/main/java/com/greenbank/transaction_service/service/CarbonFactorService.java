package com.greenbank.transaction_service.service;

import org.springframework.stereotype.Service;
import lombok.RequiredArgsConstructor;
import com.greenbank.transaction_service.repository.CarbonFactorRepository;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.util.Map;

@Service
@RequiredArgsConstructor
public class CarbonFactorService {
    private final CarbonFactorRepository factors;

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

    public BigDecimal computeKg(BigDecimal amount, String category) {
        return computeKg(amount, category, "MA", LocalDate.now());
    }

    public BigDecimal computeKg(BigDecimal amount, String category, String region, LocalDate effectiveOn) {
        if (amount == null) return BigDecimal.ZERO;
        if (category == null || category.isBlank()) {
            return amount.multiply(FACTORS.get("DEFAULT")).setScale(4, RoundingMode.HALF_UP);
        }
        BigDecimal factor = factors
                .findFirstByCategory_CodeAndRegionAndActiveTrueAndEffectiveFromLessThanEqualOrderByEffectiveFromDesc(
                        category.trim().toUpperCase(), region.trim().toUpperCase(), effectiveOn)
                .or(() -> factors
                        .findFirstByCategory_CodeAndRegionAndActiveTrueAndEffectiveFromLessThanEqualOrderByEffectiveFromDesc(
                                category.trim().toUpperCase(), "GLOBAL", effectiveOn))
                .map(com.greenbank.transaction_service.entity.CarbonFactor::getKgCo2ePerMad)
                .orElseGet(() -> factorFor(category));
        return amount.multiply(factor).setScale(4, RoundingMode.HALF_UP);
    }
}
