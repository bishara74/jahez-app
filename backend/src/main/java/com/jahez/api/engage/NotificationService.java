package com.jahez.api.engage;

import com.jahez.api.model.GeoPoint;
import com.jahez.api.model.Order;
import com.jahez.api.model.OrderStatus;
import com.jahez.api.service.OrderEvents;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.UUID;

/** The in-app inbox: order updates and offers, in English and Arabic. Open apps hear about new ones live. */
@Service
public class NotificationService implements OrderEvents {

    public record Notification(String id, String kind, String titleEn, String titleAr, String bodyEn, String bodyAr,
                               String orderId, boolean read, Instant createdAt) {}

    private final JdbcClient db;
    private final Clock clock = Clock.systemUTC();

    public NotificationService(JdbcClient db) {
        this.db = db;
    }

    public List<Notification> forUser(String userId) {
        return db.sql("select * from notifications where user_id = ? order by created_at desc limit 50")
                .param(userId)
                .query((rs, n) -> new Notification(rs.getString("id"), rs.getString("kind"), rs.getString("title_en"),
                        rs.getString("title_ar"), rs.getString("body_en"), rs.getString("body_ar"),
                        rs.getString("order_id"), rs.getObject("read_at", OffsetDateTime.class) != null,
                        rs.getObject("created_at", OffsetDateTime.class).toInstant()))
                .list();
    }

    public void markAllRead(String userId) {
        db.sql("update notifications set read_at = ? where user_id = ? and read_at is null")
                .params(now(), userId).update();
    }

    /** A first message for a new account, pointing at an offer. */
    public void welcome(String userId, String name) {
        add(userId, "offer", "Ahlan " + name + "!", "أهلًا " + name + "!",
                "Use AHLAN15 for 15% off your first order, or FREEDELIVERY for free delivery.",
                "استخدم AHLAN15 لخصم 15% على طلبك الأول، أو FREEDELIVERY لتوصيل مجاني.", null);
    }

    @Override
    public void changed(Order o) {
        String id = o.getId();
        boolean delivery = o.isDelivery();
        switch (o.getStatus()) {
            case PREPARING -> add(o.getCustomerId(), "order", "Order " + id + " is being prepared",
                    "طلبك " + id + " قيد التحضير", "The kitchen started on your order.", "بدأ المطبخ بتحضير طلبك.", id);
            case READY -> {
                if (!delivery) add(o.getCustomerId(), "order", "Order " + id + " is ready",
                        "طلبك " + id + " جاهز", "Show this order at the counter to collect it.",
                        "أظهر هذا الطلب عند الكاونتر لاستلامه.", id);
            }
            case OUT_FOR_DELIVERY -> add(o.getCustomerId(), "order", "Order " + id + " is on the way",
                    "طلبك " + id + " في الطريق", "Follow your driver live on the map.", "تابع السائق مباشرة على الخريطة.", id);
            case DELIVERED, PICKED_UP -> add(o.getCustomerId(), "order", "Enjoy your order",
                    "بالهنا والشفا", "You earned " + o.getPointsEarned() + " points. Tap to rate it.",
                    "ربحت " + o.getPointsEarned() + " نقطة. اضغط لتقييم الطلب.", id);
            case CANCELLED -> add(o.getCustomerId(), "order", "Order " + id + " was cancelled",
                    "أُلغي الطلب " + id, "Any points or card payment have been returned.",
                    "أُعيدت النقاط أو المبلغ المدفوع بالبطاقة.", id);
            default -> { }
        }
    }

    @Override
    public void driverLocation(Order order, GeoPoint point) { }

    private void add(String userId, String kind, String titleEn, String titleAr, String bodyEn, String bodyAr,
                     String orderId) {
        db.sql("insert into notifications (id, user_id, kind, title_en, title_ar, body_en, body_ar, order_id, created_at) "
                        + "values (?, ?, ?, ?, ?, ?, ?, ?, ?)")
                .params("ntf_" + UUID.randomUUID().toString().replace("-", "").substring(0, 20), userId, kind, titleEn,
                        titleAr, bodyEn, bodyAr, orderId, now())
                .update();
    }

    private OffsetDateTime now() { return clock.instant().atOffset(ZoneOffset.UTC); }
}
