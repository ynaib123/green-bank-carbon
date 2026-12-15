package com.greenbank.transaction_service.controller;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.greenbank.transaction_service.config.SecurityConfiguration;
import com.greenbank.transaction_service.dto.ActivityCategoryRequest;
import com.greenbank.transaction_service.dto.ActivityCategoryResponse;
import com.greenbank.transaction_service.service.ReferenceDataService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(ReferenceDataController.class)
@Import(SecurityConfiguration.class)
@TestPropertySource(properties = "app.jwt.secret=test-secret-key-which-is-long-enough-32")
class ReferenceDataControllerTest {
    @Autowired MockMvc mvc;
    @Autowired ObjectMapper objectMapper;
    @MockBean ReferenceDataService referenceData;

    @Test
    void createCategory_rejectsRegularUser() throws Exception {
        mvc.perform(post("/api/categories")
                        .with(jwt().authorities(List.of(new SimpleGrantedAuthority("ROLE_USER"))))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new ActivityCategoryRequest("FLIGHTS", "Vols", true))))
                .andExpect(status().isForbidden());
        verify(referenceData, never()).createCategory(any());
    }

    @Test
    void createCategory_acceptsAdministrator() throws Exception {
        when(referenceData.createCategory(any())).thenReturn(
                new ActivityCategoryResponse("FLIGHTS", "Vols", true));

        mvc.perform(post("/api/categories")
                        .with(jwt().authorities(List.of(new SimpleGrantedAuthority("ROLE_ADMIN"))))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new ActivityCategoryRequest("FLIGHTS", "Vols", true))))
                .andExpect(status().isCreated());

        verify(referenceData).createCategory(any());
    }
}
