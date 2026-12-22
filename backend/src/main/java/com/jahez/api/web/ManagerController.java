package com.jahez.api.web;

import com.jahez.api.auth.AuthService;
import com.jahez.api.auth.CurrentUser;
import com.jahez.api.manager.Dashboard;
import com.jahez.api.manager.DashboardService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

/** Managers: how the branches are doing. MANAGER or ADMIN only (see SecurityConfig). */
@Tag(name = "Manager")
@RestController
@RequestMapping("/api/manager")
public class ManagerController {

    private final DashboardService dashboard;
    private final AuthService auth;

    public ManagerController(DashboardService dashboard, AuthService auth) {
        this.dashboard = dashboard;
        this.auth = auth;
    }

    @Operation(summary = "Sales, top dishes and delivery times for the last 7, 28 or 84 days, for one branch or all")
    @GetMapping("/dashboard")
    public Dashboard dashboard(@AuthenticationPrincipal Jwt jwt, @RequestParam(defaultValue = "28") int days,
                               @RequestParam(required = false) String branchId) {
        boolean demo = auth.user(CurrentUser.of(jwt).id()).demo();
        return dashboard.summary(days, branchId, demo);
    }
}
