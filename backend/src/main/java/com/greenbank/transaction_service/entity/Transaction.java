package com.greenbank.transaction_service.entity;

import jakarta.persistence.*;
import jakarta.validation.constraints.*;
import lombok.*;

import java.math.BigDecimal;
import java.time.Instant;

@Entity
@Table(name = "transactions")
@Getter @Setter
@NoArgsConstructor @AllArgsConstructor
@Builder
public class Transaction {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @NotNull
    @Column(name = "user_id", nullable = false)
    private Long userId;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "user_id", insertable = false, updatable = false,
            nullable = false)
    private AppUser user;

    @NotBlank @Size(max = 60)
    @Column(name = "merchant_category", nullable = false, length = 60)
    private String merchantCategory;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "merchant_category", referencedColumnName = "code",
            insertable = false, updatable = false, nullable = false)
    private ActivityCategory category;

    @NotBlank @Size(max = 2)
    private String countryCode;

    @NotBlank @Size(max = 20)
    private String channel;

    @NotNull @DecimalMin("0.01")
    @Digits(integer = 12, fraction = 2)
    private BigDecimal amount;

    @Column(name = "carbon_kg_co2e", precision = 14, scale = 4)
    private BigDecimal carbonKgCo2e;

    @Size(max = 80)
    @Column(name = "client_request_id", length = 80)
    private String clientRequestId;

    @NotBlank @Size(max = 3)
    private String currency;

    @NotNull
    private Instant createdAt;
}
