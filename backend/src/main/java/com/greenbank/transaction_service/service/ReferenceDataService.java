package com.greenbank.transaction_service.service;

import com.greenbank.transaction_service.dto.*;
import com.greenbank.transaction_service.entity.ActivityCategory;
import com.greenbank.transaction_service.entity.CarbonFactor;
import com.greenbank.transaction_service.repository.ActivityCategoryRepository;
import com.greenbank.transaction_service.repository.CarbonFactorRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class ReferenceDataService {
    private final ActivityCategoryRepository categories;
    private final CarbonFactorRepository factors;

    public List<ActivityCategoryResponse> listCategories() {
        return categories.findAllByActiveTrueOrderByDisplayNameAsc().stream()
                .map(this::categoryResponse)
                .toList();
    }

    public List<ActivityCategoryResponse> listAllCategories() {
        return categories.findAll(Sort.by(Sort.Direction.ASC, "displayName")).stream()
                .map(this::categoryResponse)
                .toList();
    }

    public List<CarbonFactorResponse> listFactors(String categoryCode) {
        return factors.findAll().stream()
                .filter(factor -> categoryCode == null
                        || factor.getCategory().getCode().equalsIgnoreCase(categoryCode))
                .map(this::factorResponse)
                .toList();
    }

    @Transactional
    public ActivityCategoryResponse createCategory(ActivityCategoryRequest request) {
        String code = request.code().trim().toUpperCase();
        if (categories.existsById(code)) {
            throw new IllegalArgumentException("Category code already exists");
        }
        return categoryResponse(categories.save(ActivityCategory.builder()
                .code(code)
                .displayName(request.displayName().trim())
                .active(request.active())
                .build()));
    }

    @Transactional
    public ActivityCategoryResponse updateCategory(String code, ActivityCategoryRequest request) {
        ActivityCategory category = categories.findById(code)
                .orElseThrow(() -> new NoSuchElementException("Category not found: " + code));
        if (!category.getCode().equalsIgnoreCase(request.code())) {
            throw new IllegalArgumentException("Category code cannot be changed");
        }
        category.setDisplayName(request.displayName().trim());
        category.setActive(request.active());
        return categoryResponse(categories.save(category));
    }

    @Transactional
    public void deleteCategory(String code) {
        ActivityCategory category = categories.findById(code)
                .orElseThrow(() -> new NoSuchElementException("Category not found: " + code));
        category.setActive(false);
        categories.save(category);
    }

    @Transactional
    public CarbonFactorResponse createFactor(CarbonFactorRequest request) {
        ActivityCategory category = categories.findById(request.categoryCode().trim().toUpperCase())
                .orElseThrow(() -> new NoSuchElementException(
                        "Category not found: " + request.categoryCode()));
        CarbonFactor factor = factors.save(CarbonFactor.builder()
                .category(category)
                .region(request.region().trim().toUpperCase())
                .kgCo2ePerMad(request.kgCo2ePerMad())
                .effectiveFrom(request.effectiveFrom())
                .active(request.active())
                .build());
        return factorResponse(factor);
    }

    @Transactional
    public CarbonFactorResponse updateFactor(Long id, CarbonFactorRequest request) {
        CarbonFactor factor = factors.findById(id)
                .orElseThrow(() -> new NoSuchElementException("Carbon factor not found: " + id));
        ActivityCategory category = categories.findById(request.categoryCode().trim().toUpperCase())
                .orElseThrow(() -> new NoSuchElementException(
                        "Category not found: " + request.categoryCode()));
        factor.setCategory(category);
        factor.setRegion(request.region().trim().toUpperCase());
        factor.setKgCo2ePerMad(request.kgCo2ePerMad());
        factor.setEffectiveFrom(request.effectiveFrom());
        factor.setActive(request.active());
        return factorResponse(factors.save(factor));
    }

    @Transactional
    public void deleteFactor(Long id) {
        CarbonFactor factor = factors.findById(id)
                .orElseThrow(() -> new NoSuchElementException("Carbon factor not found: " + id));
        factor.setActive(false);
        factors.save(factor);
    }

    private ActivityCategoryResponse categoryResponse(ActivityCategory category) {
        return new ActivityCategoryResponse(
                category.getCode(), category.getDisplayName(), category.isActive());
    }

    private CarbonFactorResponse factorResponse(CarbonFactor factor) {
        return new CarbonFactorResponse(
                factor.getId(),
                factor.getCategory().getCode(),
                factor.getRegion(),
                factor.getKgCo2ePerMad(),
                factor.getEffectiveFrom(),
                factor.isActive());
    }
}
