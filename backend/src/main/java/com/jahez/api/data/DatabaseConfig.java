package com.jahez.api.data;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import javax.sql.DataSource;
import java.net.URI;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;

/**
 * Picks the database from DATABASE_URL. Paste Neon's connection string as is
 * (postgresql://user:password@host/db?sslmode=require); a jdbc: URL works too.
 * Without DATABASE_URL the API runs on an in-memory H2 database, so it starts with zero setup.
 */
@Configuration
public class DatabaseConfig {

    @Bean
    public DataSource dataSource(@Value("${DATABASE_URL:}") String url) {
        HikariConfig cfg = new HikariConfig();
        cfg.setMaximumPoolSize(5);
        cfg.setPoolName("jahez");
        if (url.isBlank()) {
            cfg.setJdbcUrl("jdbc:h2:mem:jahez;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DB_CLOSE_DELAY=-1");
            cfg.setUsername("sa");
        } else if (url.startsWith("jdbc:")) {
            cfg.setJdbcUrl(url);
        } else {
            Postgres pg = Postgres.parse(url);
            cfg.setJdbcUrl(pg.jdbcUrl());
            cfg.setUsername(pg.user());
            cfg.setPassword(pg.password());
        }
        return new HikariDataSource(cfg);
    }

    /** A postgres:// or postgresql:// URL split into what JDBC needs. */
    record Postgres(String jdbcUrl, String user, String password) {
        static Postgres parse(String url) {
            URI uri = URI.create(url);
            String user = null, password = null;
            if (uri.getRawUserInfo() != null) {
                String[] parts = uri.getRawUserInfo().split(":", 2);
                user = URLDecoder.decode(parts[0], StandardCharsets.UTF_8);
                if (parts.length > 1) password = URLDecoder.decode(parts[1], StandardCharsets.UTF_8);
            }
            String port = uri.getPort() > 0 ? ":" + uri.getPort() : "";
            String query = uri.getRawQuery() == null ? "sslmode=require" : uri.getRawQuery();
            // libpq-only options that the JDBC driver rejects.
            query = query.replaceAll("(^|&)channel_binding=[^&]*", "").replaceAll("^&", "");
            return new Postgres("jdbc:postgresql://" + uri.getHost() + port + uri.getRawPath() + "?" + query,
                    user, password);
        }
    }
}
