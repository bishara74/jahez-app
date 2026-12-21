package com.jahez.api.payments;

import com.jahez.api.auth.User;
import com.jahez.api.auth.UserStore;
import com.jahez.api.model.Order;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.time.ZoneOffset;
import java.util.UUID;

/**
 * Money for orders. Card charges go through the configured {@link CardProvider}; cash is marked as due and
 * settled when the customer collects the order or the driver hands it over. Every movement is written to
 * the payments table.
 */
@Service
public class PaymentService {

    private static final Logger log = LoggerFactory.getLogger(PaymentService.class);
    public static final String CURRENCY = "ILS";

    private final CardProvider cards;
    private final UserStore users;
    private final JdbcClient db;
    private final String appUrl;
    private final Clock clock = Clock.systemUTC();

    public PaymentService(CardProvider cards, UserStore users, JdbcClient db,
                          @Value("${jahez.app-url:http://localhost:5000}") String appUrl) {
        this.cards = cards;
        this.users = users;
        this.db = db;
        this.appUrl = appUrl;
    }

    public String provider() { return cards.name(); }

    /**
     * Pays for a new order before it is saved. Cash just becomes due. A declined card throws
     * {@link PaymentException} and the order is not created.
     */
    public void pay(Order o, PaymentMethod method, String cardToken) {
        if (method != PaymentMethod.CARD) {
            o.withPayment(PaymentMethod.CASH, PaymentStatus.DUE, null, null, null);
            return;
        }
        String email = users.byId(o.getCustomerId()).map(User::email).filter(e -> e != null && !e.isBlank())
                .orElse("guest@jahez.example");
        CardProvider.Charge c = cards.charge(new CardProvider.ChargeRequest(o.getId(), o.getTotal(), CURRENCY, email,
                cardToken, appUrl + "/?payment=" + o.getId()));
        record(o, cards.name(), "CHARGE", c.status(), c.reference());
        if (c.status() == PaymentStatus.FAILED) {
            throw new PaymentException(c.message() == null ? "Your card was declined." : c.message());
        }
        o.withPayment(PaymentMethod.CARD, c.status(), c.reference(), c.brand(), c.last4());
        o.setPaymentUrl(c.redirectUrl());
    }

    /** The customer came back from the provider's page: did they pay? Returns the new status. */
    public PaymentStatus confirm(Order o) {
        if (o.getPaymentStatus() != PaymentStatus.PENDING) return o.getPaymentStatus();
        CardProvider.Charge c = cards.verify(o.getPaymentRef());
        if (c.status() == PaymentStatus.PENDING) return PaymentStatus.PENDING;
        o.withPayment(PaymentMethod.CARD, c.status(), o.getPaymentRef(),
                c.brand() != null ? c.brand() : o.getCardBrand(), c.last4() != null ? c.last4() : o.getCardLast4());
        record(o, cards.name(), "CHARGE", c.status(), c.reference());
        return c.status();
    }

    /** The order reached the customer: cash changes hands. */
    public void handedOver(Order o) {
        if (o.getPaymentMethod() == PaymentMethod.CASH && o.getPaymentStatus() == PaymentStatus.DUE) {
            o.setPaymentStatus(PaymentStatus.PAID);
            record(o, "cash", "CHARGE", PaymentStatus.PAID, null);
        }
    }

    /** The order was cancelled: give card money back, and nothing is owed in cash any more. */
    public void cancelled(Order o) {
        switch (o.getPaymentStatus()) {
            case PAID -> {
                if (o.getPaymentMethod() == PaymentMethod.CARD) {
                    try {
                        cards.refund(o.getPaymentRef(), o.getTotal());
                    } catch (RuntimeException e) {
                        // Still mark it: the payments row shows the refund to follow up on with the provider.
                        log.warn("Refund for {} failed at {}: {}", o.getId(), cards.name(), e.getMessage());
                    }
                    o.setPaymentStatus(PaymentStatus.REFUNDED);
                    record(o, cards.name(), "REFUND", PaymentStatus.REFUNDED, o.getPaymentRef());
                }
            }
            case DUE, PENDING -> o.setPaymentStatus(PaymentStatus.VOID);
            default -> { }
        }
    }

    private void record(Order o, String provider, String kind, PaymentStatus status, String reference) {
        db.sql("insert into payments (id, order_id, provider, kind, amount, status, reference, created_at) "
                        + "values (?, ?, ?, ?, ?, ?, ?, ?)")
                .params("pay_" + UUID.randomUUID().toString().replace("-", "").substring(0, 20), o.getId(), provider,
                        kind, o.getTotal(), status.name(), reference, clock.instant().atOffset(ZoneOffset.UTC))
                .update();
    }
}
