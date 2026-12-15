package com.greenbank.transaction_service.repository;

import com.greenbank.transaction_service.entity.Challenge;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.List;

public interface ChallengeRepository extends JpaRepository<Challenge, Long> {
    List<Challenge> findAllByActiveTrueAndStartsOnLessThanEqualAndEndsOnGreaterThanEqualOrderByStartsOnAsc(
            LocalDate startsBefore, LocalDate endsAfter);
}
