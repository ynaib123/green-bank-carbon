package com.greenbank.transaction_service.controller;

import com.greenbank.transaction_service.dto.*;
import com.greenbank.transaction_service.service.ChallengeService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/challenges")
@RequiredArgsConstructor
public class ChallengeController {
    private final ChallengeService challenges;

    @GetMapping
    public List<ChallengeResponse> listActive() {
        return challenges.listActive();
    }

    @GetMapping("/me")
    public List<ChallengeProgressResponse> myProgress(@AuthenticationPrincipal Jwt jwt) {
        return challenges.listMyProgress(userId(jwt));
    }

    @PostMapping("/{id}/join")
    @ResponseStatus(HttpStatus.CREATED)
    public ChallengeProgressResponse join(
            @AuthenticationPrincipal Jwt jwt,
            @PathVariable Long id) {
        return challenges.join(id, userId(jwt));
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasRole('ADMIN')")
    public ChallengeResponse create(@Valid @RequestBody ChallengeRequest request) {
        return challenges.create(request);
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasRole('ADMIN')")
    public ChallengeResponse update(
            @PathVariable Long id,
            @Valid @RequestBody ChallengeRequest request) {
        return challenges.update(id, request);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    @PreAuthorize("hasRole('ADMIN')")
    public void delete(@PathVariable Long id) {
        challenges.delete(id);
    }

    private Long userId(Jwt jwt) {
        return Long.valueOf(jwt.getSubject());
    }
}
