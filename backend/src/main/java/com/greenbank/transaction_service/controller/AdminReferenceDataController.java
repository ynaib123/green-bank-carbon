package com.greenbank.transaction_service.controller;

import com.greenbank.transaction_service.dto.ActivityCategoryResponse;
import com.greenbank.transaction_service.dto.CarbonFactorResponse;
import com.greenbank.transaction_service.dto.ChallengeResponse;
import com.greenbank.transaction_service.service.ChallengeService;
import com.greenbank.transaction_service.service.ReferenceDataService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/admin")
@RequiredArgsConstructor
@PreAuthorize("hasRole('ADMIN')")
public class AdminReferenceDataController {
    private final ReferenceDataService referenceData;
    private final ChallengeService challenges;

    @GetMapping("/categories")
    public List<ActivityCategoryResponse> categories() {
        return referenceData.listAllCategories();
    }

    @GetMapping("/carbon-factors")
    public List<CarbonFactorResponse> factors() {
        return referenceData.listFactors(null);
    }

    @GetMapping("/challenges")
    public List<ChallengeResponse> challenges() {
        return challenges.listAll();
    }
}
