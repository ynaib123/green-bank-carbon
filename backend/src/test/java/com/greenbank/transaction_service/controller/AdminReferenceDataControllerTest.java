package com.greenbank.transaction_service.controller;

import com.greenbank.transaction_service.config.SecurityConfiguration;
import com.greenbank.transaction_service.dto.ActivityCategoryResponse;
import com.greenbank.transaction_service.service.ChallengeService;
import com.greenbank.transaction_service.service.ReferenceDataService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(AdminReferenceDataController.class)
@Import(SecurityConfiguration.class)
@TestPropertySource(properties = "app.jwt.secret=test-secret-key-which-is-long-enough-32")
class AdminReferenceDataControllerTest {
    @Autowired MockMvc mvc;
    @MockBean ReferenceDataService referenceData;
    @MockBean ChallengeService challenges;

    @Test
    void inactiveReferenceData_isVisibleOnlyToAdministrators() throws Exception {
        when(referenceData.listAllCategories()).thenReturn(List.of(
                new ActivityCategoryResponse("ARCHIVED", "Archived category", false)));

        mvc.perform(get("/api/admin/categories")
                        .with(jwt().authorities(
                                new org.springframework.security.core.authority.SimpleGrantedAuthority(
                                        "ROLE_ADMIN"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].code").value("ARCHIVED"))
                .andExpect(jsonPath("$[0].active").value(false));

        mvc.perform(get("/api/admin/categories")
                        .with(jwt().authorities(
                                new org.springframework.security.core.authority.SimpleGrantedAuthority(
                                        "ROLE_USER"))))
                .andExpect(status().isForbidden());
    }
}
