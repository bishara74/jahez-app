package com.sumac.orders;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableScheduling
public class SumacApplication {
    public static void main(String[] args) {
        SpringApplication.run(SumacApplication.class, args);
    }
}
