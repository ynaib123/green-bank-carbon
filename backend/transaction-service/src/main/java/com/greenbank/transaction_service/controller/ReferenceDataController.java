package com.greenbank.transaction_service.controller;

import com.greenbank.transaction_service.dto.*;
import com.greenbank.transaction_service.service.ReferenceDataService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
public class ReferenceDataController {
    private final ReferenceDataService referenceData;

    @GetMapping("/categories")
    public List<ActivityCategoryResponse> categories() {
        return referenceData.listCategories();
    }

    @PostMapping("/categories")
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasRole('ADMIN')")
    public ActivityCategoryResponse createCategory(
            @Valid @RequestBody ActivityCategoryRequest request) {
        return referenceData.createCategory(request);
    }

    @PutMapping("/categories/{code}")
    @PreAuthorize("hasRole('ADMIN')")
    public ActivityCategoryResponse updateCategory(
            @PathVariable String code,
            @Valid @RequestBody ActivityCategoryRequest request) {
        return referenceData.updateCategory(code, request);
    }

    @DeleteMapping("/categories/{code}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    @PreAuthorize("hasRole('ADMIN')")
    public void deleteCategory(@PathVariable String code) {
        referenceData.deleteCategory(code);
    }

    @GetMapping("/carbon-factors")
    public List<CarbonFactorResponse> factors(
            @RequestParam(required = false) String category) {
        return referenceData.listFactors(category);
    }

    @PostMapping("/carbon-factors")
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasRole('ADMIN')")
    public CarbonFactorResponse createFactor(@Valid @RequestBody CarbonFactorRequest request) {
        return referenceData.createFactor(request);
    }

    @PutMapping("/carbon-factors/{id}")
    @PreAuthorize("hasRole('ADMIN')")
    public CarbonFactorResponse updateFactor(
            @PathVariable Long id,
            @Valid @RequestBody CarbonFactorRequest request) {
        return referenceData.updateFactor(id, request);
    }

    @DeleteMapping("/carbon-factors/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    @PreAuthorize("hasRole('ADMIN')")
    public void deleteFactor(@PathVariable Long id) {
        referenceData.deleteFactor(id);
    }
}
