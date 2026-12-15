package com.greenbank.transaction_service.repository;

import com.greenbank.transaction_service.entity.CarbonFactor;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.Optional;

public interface CarbonFactorRepository extends JpaRepository<CarbonFactor, Long> {
    Optional<CarbonFactor> findFirstByCategory_CodeAndRegionAndActiveTrueAndEffectiveFromLessThanEqualOrderByEffectiveFromDesc(
            String categoryCode, String region, LocalDate effectiveOn);
}
