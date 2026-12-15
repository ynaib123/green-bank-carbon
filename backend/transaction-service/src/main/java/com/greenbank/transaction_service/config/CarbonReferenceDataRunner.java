package com.greenbank.transaction_service.config;

import com.greenbank.transaction_service.entity.ActivityCategory;
import com.greenbank.transaction_service.entity.CarbonFactor;
import com.greenbank.transaction_service.repository.ActivityCategoryRepository;
import com.greenbank.transaction_service.repository.CarbonFactorRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.Map;

@Component
@RequiredArgsConstructor
public class CarbonReferenceDataRunner implements ApplicationRunner {
    private static final Map<String, String> CATEGORIES = Map.of(
            "GROCERIES", "Courses",
            "TRANSPORT", "Transport",
            "ELECTRONICS", "Électronique",
            "CLOTHING", "Vêtements",
            "RESTAURANT", "Restaurant");
    private static final Map<String, String> DEMO_FACTORS = Map.of(
            "GROCERIES", "0.002000",
            "TRANSPORT", "0.004000",
            "ELECTRONICS", "0.006000",
            "CLOTHING", "0.003000",
            "RESTAURANT", "0.003500");

    private final ActivityCategoryRepository categories;
    private final CarbonFactorRepository factors;

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        CATEGORIES.forEach((code, label) -> {
            ActivityCategory category = categories.findById(code)
                    .orElseGet(() -> categories.save(ActivityCategory.builder()
                            .code(code)
                            .displayName(label)
                            .active(true)
                            .build()));
            boolean hasMaFactor = factors
                    .findFirstByCategory_CodeAndRegionAndActiveTrueAndEffectiveFromLessThanEqualOrderByEffectiveFromDesc(
                            code, "MA", LocalDate.now())
                    .isPresent();
            if (!hasMaFactor) {
                factors.save(CarbonFactor.builder()
                        .category(category)
                        .region("MA")
                        .kgCo2ePerMad(new BigDecimal(DEMO_FACTORS.get(code)))
                        .effectiveFrom(LocalDate.of(2025, 1, 1))
                        .active(true)
                        .build());
            }
        });
    }
}
