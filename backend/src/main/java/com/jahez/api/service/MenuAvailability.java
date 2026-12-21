package com.jahez.api.service;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

/** Which menu items staff have marked as sold out. Cached in memory; the table is tiny. */
@Service
public class MenuAvailability {

    private final JdbcClient db;
    private volatile Set<String> soldOut;

    public MenuAvailability(JdbcClient db) {
        this.db = db;
    }

    public Set<String> soldOut() {
        Set<String> s = soldOut;
        if (s == null) {
            s = ConcurrentHashMap.newKeySet();
            s.addAll(db.sql("select item_id from menu_availability where sold_out").query(String.class).list());
            soldOut = s;
        }
        return s;
    }

    public synchronized void set(String itemId, boolean isSoldOut, String staffId) {
        int n = db.sql("update menu_availability set sold_out = ?, updated_by = ?, updated_at = ? where item_id = ?")
                .params(isSoldOut, staffId, Instant.now().atOffset(ZoneOffset.UTC), itemId).update();
        if (n == 0) {
            db.sql("insert into menu_availability (item_id, sold_out, updated_by, updated_at) values (?, ?, ?, ?)")
                    .params(itemId, isSoldOut, staffId, Instant.now().atOffset(ZoneOffset.UTC)).update();
        }
        if (isSoldOut) soldOut().add(itemId);
        else soldOut().remove(itemId);
    }
}
