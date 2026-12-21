package com.jahez.api.payments;

import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/** The Lahza gateway against a stand-in server, since the demo has no live keys. */
class LahzaProviderTest {

    private HttpServer server;
    private LahzaProvider lahza;
    private volatile int status = 200;
    private volatile String answer = "{}";
    private final List<String> requests = new CopyOnWriteArrayList<>();

    @BeforeEach
    void start() throws Exception {
        server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/", ex -> {
            requests.add(ex.getRequestMethod() + " " + ex.getRequestURI() + " "
                    + ex.getRequestHeaders().getFirst("Authorization") + " "
                    + new String(ex.getRequestBody().readAllBytes(), StandardCharsets.UTF_8));
            byte[] out = answer.getBytes(StandardCharsets.UTF_8);
            ex.getResponseHeaders().add("Content-Type", "application/json");
            ex.sendResponseHeaders(status, out.length);
            ex.getResponseBody().write(out);
            ex.close();
        });
        server.start();
        lahza = new LahzaProvider("sk_test", "http://127.0.0.1:" + server.getAddress().getPort());
    }

    @AfterEach
    void stop() { server.stop(0); }

    private CardProvider.ChargeRequest request() {
        return new CardProvider.ChargeRequest("J-1050", new BigDecimal("36.50"), "ILS", "sami@example.com", null,
                "https://app.example/?payment=J-1050");
    }

    @Test
    void sendsTheCustomerToTheCheckoutPageWithTheAmountInAgorot() {
        answer = "{\"status\":true,\"data\":{\"authorization_url\":\"https://pay.example/x\",\"reference\":\"ref-1\"}}";
        CardProvider.Charge c = lahza.charge(request());
        assertThat(c.status()).isEqualTo(PaymentStatus.PENDING);
        assertThat(c.redirectUrl()).isEqualTo("https://pay.example/x");
        assertThat(c.reference()).isEqualTo("ref-1");
        assertThat(requests.get(0)).startsWith("POST /transaction/initialize Bearer sk_test").contains("\"3650\"")
                .contains("payment=J-1050");
    }

    @Test
    void readsHowAPaymentEnded() {
        answer = "{\"data\":{\"status\":\"success\",\"authorization\":{\"card_type\":\"visa\",\"last4\":\"4242\"}}}";
        assertThat(lahza.verify("r").status()).isEqualTo(PaymentStatus.PAID);
        assertThat(lahza.verify("r").last4()).isEqualTo("4242");
        answer = "{\"data\":{\"status\":\"abandoned\"}}";
        assertThat(lahza.verify("r").status()).isEqualTo(PaymentStatus.FAILED);
        answer = "{\"data\":{\"status\":\"ongoing\"}}";
        assertThat(lahza.verify("r").status()).isEqualTo(PaymentStatus.PENDING);
    }

    @Test
    void refundsInAgorot() {
        lahza.refund("ref-1", new BigDecimal("12.00"));
        assertThat(requests.get(0)).startsWith("POST /refund").contains("\"1200\"").contains("ref-1");
    }

    @Test
    void anOutageIsAPaymentErrorSoTheOrderIsDroppedAndPointsReturn() {
        status = 503;
        assertThatThrownBy(() -> lahza.charge(request())).isInstanceOf(PaymentException.class);
        // Still unknown how it ended: the order keeps waiting instead of being cancelled.
        assertThat(lahza.verify("r").status()).isEqualTo(PaymentStatus.PENDING);
        server.stop(0);
        assertThatThrownBy(() -> lahza.charge(request())).isInstanceOf(PaymentException.class);
    }

    @Test
    void needsAKey() {
        assertThatThrownBy(() -> new LahzaProvider(" ", "http://localhost")).isInstanceOf(IllegalStateException.class);
    }
}
