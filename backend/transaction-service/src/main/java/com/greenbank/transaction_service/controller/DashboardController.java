package com.greenbank.transaction_service.controller;

import com.greenbank.transaction_service.dto.DashboardResponse;
import com.greenbank.transaction_service.service.DashboardService;
import lombok.RequiredArgsConstructor;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;

@RestController
@RequestMapping("/api/dashboard")
@RequiredArgsConstructor
public class DashboardController {
    private final DashboardService dashboard;

    @GetMapping
    public DashboardResponse currentMonth(@AuthenticationPrincipal Jwt jwt) {
        return dashboard.currentMonth(Long.valueOf(jwt.getSubject()));
    }

    @GetMapping("/summary")
    public DashboardResponse summary(
            @AuthenticationPrincipal Jwt jwt,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to) {
        return dashboard.summarize(Long.valueOf(jwt.getSubject()), from, to);
    }
}
