package com.greenbank.transaction_service.repository;

import com.greenbank.transaction_service.entity.ActivityCategory;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ActivityCategoryRepository extends JpaRepository<ActivityCategory, String> {
    List<ActivityCategory> findAllByActiveTrueOrderByDisplayNameAsc();
}
