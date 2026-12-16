package com.greenbank.transaction_service.service;

import com.greenbank.transaction_service.dto.*;
import com.greenbank.transaction_service.entity.*;
import com.greenbank.transaction_service.repository.*;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.*;
import java.util.List;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class ChallengeService {
    private final ChallengeRepository challenges;
    private final ChallengeParticipationRepository participations;
    private final AppUserRepository users;
    private final TransactionRepository transactions;
    private final CarbonFactorService carbon;

    public List<ChallengeResponse> listActive() {
        LocalDate today = LocalDate.now(ZoneOffset.UTC);
        return challenges
                .findAllByActiveTrueAndStartsOnLessThanEqualAndEndsOnGreaterThanEqualOrderByStartsOnAsc(
                        today, today)
                .stream()
                .map(this::response)
                .toList();
    }

    public List<ChallengeResponse> listAll() {
        return challenges.findAll().stream()
                .map(this::response)
                .toList();
    }

    public List<ChallengeProgressResponse> listMyProgress(Long userId) {
        return participations.findAllByUserIdOrderByJoinedAtDesc(userId).stream()
                .map(participation -> progress(participation, userId))
                .toList();
    }

    @Transactional
    public ChallengeProgressResponse join(Long challengeId, Long userId) {
        Challenge challenge = challenges.findById(challengeId)
                .orElseThrow(() -> new NoSuchElementException("Challenge not found: " + challengeId));
        LocalDate today = LocalDate.now(ZoneOffset.UTC);
        if (!challenge.isActive() || today.isBefore(challenge.getStartsOn()) || today.isAfter(challenge.getEndsOn())) {
            throw new IllegalArgumentException("Challenge is not currently active");
        }
        if (participations.existsByChallengeIdAndUserId(challengeId, userId)) {
            throw new IllegalArgumentException("Already participating in this challenge");
        }
        AppUser user = users.findById(userId)
                .orElseThrow(() -> new NoSuchElementException("User not found: " + userId));
        ChallengeParticipation participation = participations.save(ChallengeParticipation.builder()
                .challenge(challenge)
                .user(user)
                .joinedAt(Instant.now())
                .build());
        return progress(participation, userId);
    }

    @Transactional
    public ChallengeResponse create(ChallengeRequest request) {
        validateDates(request.startsOn(), request.endsOn());
        return response(challenges.save(Challenge.builder()
                .title(request.title().trim())
                .description(request.description() == null ? "" : request.description().trim())
                .targetKgCo2e(request.targetKgCo2e())
                .startsOn(request.startsOn())
                .endsOn(request.endsOn())
                .active(request.active())
                .build()));
    }

    @Transactional
    public ChallengeResponse update(Long id, ChallengeRequest request) {
        validateDates(request.startsOn(), request.endsOn());
        Challenge challenge = challenges.findById(id)
                .orElseThrow(() -> new NoSuchElementException("Challenge not found: " + id));
        challenge.setTitle(request.title().trim());
        challenge.setDescription(request.description() == null ? "" : request.description().trim());
        challenge.setTargetKgCo2e(request.targetKgCo2e());
        challenge.setStartsOn(request.startsOn());
        challenge.setEndsOn(request.endsOn());
        challenge.setActive(request.active());
        return response(challenges.save(challenge));
    }

    @Transactional
    public void delete(Long id) {
        Challenge challenge = challenges.findById(id)
                .orElseThrow(() -> new NoSuchElementException("Challenge not found: " + id));
        challenge.setActive(false);
        challenges.save(challenge);
    }

    private ChallengeProgressResponse progress(ChallengeParticipation participation, Long userId) {
        Challenge challenge = participation.getChallenge();
        Instant start = challenge.getStartsOn().atStartOfDay().toInstant(ZoneOffset.UTC);
        Instant end = challenge.getEndsOn().plusDays(1).atStartOfDay().toInstant(ZoneOffset.UTC)
                .minusNanos(1);
        BigDecimal total = transactions
                .findAllByUserIdAndCreatedAtBetween(userId, start, end)
                .stream()
                .map(activity -> carbon.computeKg(
                        activity.getAmount(),
                        activity.getMerchantCategory(),
                        activity.getCountryCode(),
                        activity.getCreatedAt().atZone(ZoneOffset.UTC).toLocalDate()))
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        return new ChallengeProgressResponse(
                challenge.getId(),
                challenge.getTitle(),
                challenge.getTargetKgCo2e(),
                total.setScale(4, java.math.RoundingMode.HALF_UP),
                total.compareTo(challenge.getTargetKgCo2e()) <= 0);
    }

    private ChallengeResponse response(Challenge challenge) {
        return new ChallengeResponse(
                challenge.getId(),
                challenge.getTitle(),
                challenge.getDescription(),
                challenge.getTargetKgCo2e(),
                challenge.getStartsOn(),
                challenge.getEndsOn(),
                challenge.isActive());
    }

    private void validateDates(LocalDate startsOn, LocalDate endsOn) {
        if (endsOn.isBefore(startsOn)) {
            throw new IllegalArgumentException("Challenge end date must be on or after start date");
        }
    }
}
