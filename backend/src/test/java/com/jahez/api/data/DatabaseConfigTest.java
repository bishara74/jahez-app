package com.jahez.api.data;

import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

class DatabaseConfigTest {

    @Test
    void neonConnectionStringBecomesJdbc() {
        var pg = DatabaseConfig.Postgres.parse(
                "postgresql://jahez_owner:p%40ss@ep-cool-name-123456.eu-central-1.aws.neon.tech/neondb?sslmode=require&channel_binding=require");
        assertThat(pg.jdbcUrl()).isEqualTo(
                "jdbc:postgresql://ep-cool-name-123456.eu-central-1.aws.neon.tech/neondb?sslmode=require");
        assertThat(pg.user()).isEqualTo("jahez_owner");
        assertThat(pg.password()).isEqualTo("p@ss");
    }

    @Test
    void addsSslWhenMissing() {
        assertThat(DatabaseConfig.Postgres.parse("postgres://u:p@localhost:5432/db").jdbcUrl())
                .isEqualTo("jdbc:postgresql://localhost:5432/db?sslmode=require");
    }
}
