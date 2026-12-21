package com.jahez.api.web;

import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.info.License;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/** Title and description for the generated docs at /swagger-ui.html. */
@Configuration
public class OpenApiConfig {

    @Bean
    OpenAPI jahezOpenApi() {
        return new OpenAPI().info(new Info()
                .title("Jahez API")
                .version("0.2.0")
                .description("Menus, orders, live delivery tracking along Beit Jala streets, loyalty points and the "
                        + "AI assistant for the Jahez demo app.")
                .license(new License().name("Portfolio demo")));
    }
}
