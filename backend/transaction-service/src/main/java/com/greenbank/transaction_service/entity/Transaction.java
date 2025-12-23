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
    private Long userId;

    @NotBlank @Size(max = 60)
    private String merchantCategory;

    @NotBlank @Size(max = 2)
    private String countryCode;

    @NotBlank @Size(max = 20)
    private String channel;

    @NotNull @DecimalMin("0.01")
    @Digits(integer = 12, fraction = 2)
    private BigDecimal amount;

    @NotBlank @Size(max = 3)
    private String currency;

    @NotNull
    private Instant createdAt;
}
