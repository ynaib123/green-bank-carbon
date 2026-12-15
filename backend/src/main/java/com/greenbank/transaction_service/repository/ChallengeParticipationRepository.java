package com.greenbank.transaction_service.repository;

import com.greenbank.transaction_service.entity.ChallengeParticipation;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ChallengeParticipationRepository extends JpaRepository<ChallengeParticipation, Long> {
    boolean existsByChallengeIdAndUserId(Long challengeId, Long userId);

    List<ChallengeParticipation> findAllByUserIdOrderByJoinedAtDesc(Long userId);
}
