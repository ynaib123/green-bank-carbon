package com.greenbank.transaction_service.service;

import com.greenbank.transaction_service.dto.TransactionCreateRequest;
import com.greenbank.transaction_service.dto.TransactionResponse;
import com.greenbank.transaction_service.dto.ChallengeProgressResponse;
import com.greenbank.transaction_service.entity.*;
import com.greenbank.transaction_service.repository.*;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.data.domain.PageRequest;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@SpringBootTest
@Testcontainers(disabledWithoutDocker = true)
class ChallengePostgresIntegrationTest {
    @Container
    static final PostgreSQLContainer<?> postgres =
            new PostgreSQLContainer<>("postgres:16-alpine")
                    .withDatabaseName("greenbank_test")
                    .withUsername("greenbank_test")
                    .withPassword("greenbank_test");

    @DynamicPropertySource
    static void databaseProperties(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", postgres::getJdbcUrl);
        registry.add("spring.datasource.username", postgres::getUsername);
        registry.add("spring.datasource.password", postgres::getPassword);
        registry.add("app.jwt.secret", () -> "test-secret-key-which-is-long-enough-32");
    }

    @Autowired ChallengeService challenges;
    @Autowired TransactionService transactionService;
    @Autowired AppUserRepository users;
    @Autowired ChallengeRepository challengeRepository;
    @Autowired ChallengeParticipationRepository participations;
    @Autowired TransactionRepository transactions;
    @Autowired ActivityCategoryRepository categories;
    @Autowired PasswordEncoder passwordEncoder;

    private Long userId;
    private Long challengeId;
    private String categoryCode;

    @BeforeEach
    void setUp() {
        categoryCode = "TEST_" + UUID.randomUUID().toString().replace("-", "").substring(0, 12)
                .toUpperCase();
        ActivityCategory category = categories.save(ActivityCategory.builder()
                .code(categoryCode)
                .displayName("Test category")
                .active(true)
                .build());
        AppUser user = users.save(AppUser.builder()
                .email("challenge-" + UUID.randomUUID() + "@example.invalid")
                .passwordHash(passwordEncoder.encode("test-password"))
                .role(UserRole.USER)
                .createdAt(Instant.now())
                .build());
        userId = user.getId();

        LocalDate today = LocalDate.now(ZoneOffset.UTC);
        Challenge challenge = challengeRepository.save(Challenge.builder()
                .title("Integration challenge " + UUID.randomUUID())
                .description("PostgreSQL persistence test")
                .targetKgCo2e(new BigDecimal("10.000"))
                .startsOn(today.minusDays(1))
                .endsOn(today.plusDays(2))
                .active(true)
                .build());
        challengeId = challenge.getId();

        transactions.save(Transaction.builder()
                .userId(userId)
                .merchantCategory(category.getCode())
                .countryCode("MA")
                .channel("MOBILE")
                .amount(new BigDecimal("100.00"))
                .currency("MAD")
                .createdAt(Instant.now())
                .build());
    }

    @AfterEach
    void cleanUp() {
        if (userId != null) {
            participations.deleteAll(participations.findAllByUserIdOrderByJoinedAtDesc(userId));
            transactions.deleteAll(transactions.findByUserId(userId));
            users.deleteById(userId);
        }
        if (challengeId != null) challengeRepository.deleteById(challengeId);
        if (categoryCode != null) categories.deleteById(categoryCode);
    }

    @Test
    void joinsChallengePersistsParticipationAndCalculatesCarbonProgress() {
        ChallengeProgressResponse progress = challenges.join(challengeId, userId);

        assertThat(progress.challengeId()).isEqualTo(challengeId);
        assertThat(progress.currentKgCo2e()).isEqualByComparingTo("0.2500");
        assertThat(progress.withinTarget()).isTrue();
        assertThat(participations.existsByChallengeIdAndUserId(challengeId, userId))
                .isTrue();

        assertThatThrownBy(() -> challenges.join(challengeId, userId))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("Already participating");
        assertThat(participations.findAllByUserIdOrderByJoinedAtDesc(userId)).hasSize(1);
    }

    @Test
    void persistsClientRequestIdAndReturnsSameActivityOnRetry() {
        TransactionCreateRequest request = new TransactionCreateRequest(
                categoryCode,
                "MA",
                "MOBILE",
                new BigDecimal("25.00"),
                "MAD",
                "offline-retry-" + UUID.randomUUID());

        TransactionResponse first = transactionService.create(request, userId);
        TransactionResponse retried = transactionService.create(request, userId);

        assertThat(retried.id()).isEqualTo(first.id());
        assertThat(transactions.findByUserIdAndClientRequestId(
                userId,
                request.clientRequestId()))
                .isPresent()
                .get()
                .extracting(Transaction::getId)
                .isEqualTo(first.id());
        assertThatThrownBy(() -> transactionService.create(
                new TransactionCreateRequest(
                        categoryCode,
                        "MA",
                        "MOBILE",
                        new BigDecimal("30.00"),
                        "MAD",
                        request.clientRequestId()),
                userId))
                .isInstanceOf(org.springframework.web.server.ResponseStatusException.class);
    }

    @Test
    void searchesTransactionsByCategoryAndTextWithoutCrossingUserBoundaries() {
        var matches = transactions.searchByUserAndFilters(
                userId,
                categoryCode.substring(0, 8),
                "mobile",
                PageRequest.of(0, 10));
        var otherUserMatches = transactions.searchByUserAndFilters(
                userId + 1,
                "",
                "mobile",
                PageRequest.of(0, 10));

        assertThat(matches.getTotalElements()).isEqualTo(1);
        assertThat(matches.getContent().get(0).getUserId()).isEqualTo(userId);
        assertThat(otherUserMatches.getTotalElements()).isZero();
    }
}
