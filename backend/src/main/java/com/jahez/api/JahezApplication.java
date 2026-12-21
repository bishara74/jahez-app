package com.jahez.api;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableScheduling
public class JahezApplication {
    public static void main(String[] args) {
        SpringApplication.run(JahezApplication.class, args);
    }
}
