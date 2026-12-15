package com.greenbank.transaction_service.entity;

import jakarta.persistence.*;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.*;

import java.math.BigDecimal;
import java.time.LocalDate;

@Entity
@Table(name = "carbon_factors", indexes = {
        @Index(name = "idx_factor_lookup", columnList = "category_code,region,effective_from")
})
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class CarbonFactor {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "category_code", nullable = false)
    private ActivityCategory category;

    @NotBlank
    @Size(max = 2)
    @Column(nullable = false, length = 2)
    private String region;

    @NotNull
    @DecimalMin("0.000001")
    @Column(nullable = false, precision = 12, scale = 6)
    private BigDecimal kgCo2ePerMad;

    @NotNull
    @Column(name = "effective_from", nullable = false)
    private LocalDate effectiveFrom;

    @Column(nullable = false)
    private boolean active;
}
