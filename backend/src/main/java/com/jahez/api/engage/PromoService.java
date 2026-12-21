package com.jahez.api.engage;

import com.jahez.api.model.Fulfillment;
import com.jahez.api.service.BadRequestException;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Clock;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.Locale;

/** Promo codes: checked when the customer applies one, and again when the order is placed. */
@Service
public class PromoService {

    /** What a code is worth on a given basket. foodPart is the share taken off the food (points use it). */
    public record Quote(String code, BigDecimal discount, BigDecimal foodPart, String descriptionEn,
                        String descriptionAr) {}

    /** A code shown to the customer as an offer. */
    public record Offer(String code, String descriptionEn, String descriptionAr) {}

    private record Promo(String code, String en, String ar, int percent, BigDecimal amount, boolean freeDelivery,
                         BigDecimal minSubtotal, boolean firstOrder, int usesPerCustomer, OffsetDateTime expires,
                         boolean active) {}

    private final JdbcClient db;
    private final Clock clock = Clock.systemUTC();

    public PromoService(JdbcClient db) {
        this.db = db;
    }

    public List<Offer> offers() {
        return db.sql("select code, description_en, description_ar from promo_codes where active = true "
                        + "and (expires_at is null or expires_at > ?) order by code")
                .param(OffsetDateTime.now(clock))
                .query((rs, n) -> new Offer(rs.getString(1), rs.getString(2), rs.getString(3))).list();
    }

    /**
     * @param subtotal food before any discount; @param food after the points discount
     * @throws BadRequestException with a message the customer can act on
     */
    public Quote quote(String customerId, String rawCode, BigDecimal subtotal, BigDecimal food,
                       Fulfillment fulfillment, BigDecimal deliveryFee) {
        String code = rawCode == null ? "" : rawCode.trim().toUpperCase(Locale.ROOT);
        Promo p = db.sql("select * from promo_codes where code = ?").param(code)
                .query((rs, n) -> new Promo(rs.getString("code"), rs.getString("description_en"),
                        rs.getString("description_ar"), rs.getInt("percent_off"), rs.getBigDecimal("amount_off"),
                        rs.getBoolean("free_delivery"), rs.getBigDecimal("min_subtotal"), rs.getBoolean("first_order"),
                        rs.getInt("uses_per_customer"), rs.getObject("expires_at", OffsetDateTime.class),
                        rs.getBoolean("active")))
                .optional().orElse(null);
        if (p == null || !p.active() || (p.expires() != null && p.expires().isBefore(OffsetDateTime.now(clock)))) {
            throw new BadRequestException("That code isn't valid.");
        }
        if (subtotal.compareTo(p.minSubtotal()) < 0) {
            throw new BadRequestException(code + " needs an order of at least ₪" + p.minSubtotal().stripTrailingZeros()
                    .toPlainString() + ".");
        }
        int placed = db.sql("select count(*) from orders where customer_id = ? and status <> 'CANCELLED'")
                .param(customerId).query(Integer.class).single();
        if (p.firstOrder() && placed > 0) throw new BadRequestException(code + " is for your first order.");
        int used = db.sql("select count(*) from orders where customer_id = ? and promo_code = ? and status <> 'CANCELLED'")
                .params(customerId, code).query(Integer.class).single();
        if (used >= p.usesPerCustomer()) throw new BadRequestException("You've already used " + code + ".");

        BigDecimal foodPart = BigDecimal.ZERO;
        BigDecimal feePart = BigDecimal.ZERO;
        if (p.freeDelivery()) {
            if (fulfillment != Fulfillment.DELIVERY) throw new BadRequestException(code + " is for delivery orders.");
            feePart = deliveryFee;
        }
        if (p.percent() > 0) {
            foodPart = food.multiply(BigDecimal.valueOf(p.percent())).divide(BigDecimal.valueOf(100), 2,
                    RoundingMode.HALF_UP);
        }
        foodPart = foodPart.add(p.amount()).min(food).setScale(2, RoundingMode.HALF_UP);
        return new Quote(code, foodPart.add(feePart).setScale(2, RoundingMode.HALF_UP), foodPart, p.en(), p.ar());
    }
}
