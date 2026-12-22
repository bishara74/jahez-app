# Architecture

[Back to the README](../README.md)

One Spring Boot API, one Flutter app and one Postgres database. The Flutter app holds the customer, kitchen, driver and manager screens and shows the ones that match the role in the signed-in user's token.

## The life of a delivery order

```mermaid
sequenceDiagram
    autonumber
    actor C as Customer
    participant API as Spring Boot API
    participant DB as Postgres
    actor K as Kitchen
    actor D as Driver

    C->>API: POST /api/orders (items, points, promo code, card token)
    API->>API: Price the order from the server's own menu
    API->>API: Charge the card (declined: refund points, no order)
    API->>DB: Save order, payment and points
    API-->>K: Socket nudge: the board changed
    K->>API: Accept, then mark ready
    API-->>C: Socket nudge: PREPARING, then READY
    API-->>D: Socket nudge: a job is waiting
    D->>API: Take the delivery and share location
    API-->>C: Socket nudge: driver position
    D->>API: Mark delivered
    API->>DB: Settle cash, credit loyalty points
    API-->>C: Socket nudge: DELIVERED
```

If nobody is signed in as staff or driver, a scheduled task plays both parts, so a visitor on their own still sees a whole order from start to finish. As soon as a real person accepts an order, the timer leaves it alone.

## Design decisions

### Sockets carry nudges, not data

A socket message says "order J-1048 changed" or gives a driver's position. The app then fetches the order through the normal API. That keeps the permission checks in one place, and a missed message does no harm because slow polling covers it. The socket authenticates with its first message instead of a token in the URL, which would end up in server logs. It reconnects with backoff and jitter, so a server restart isn't hit by every app at once.

Code: [`LiveHub.java`](../backend/src/main/java/com/jahez/api/live/LiveHub.java), [`live_socket.dart`](../app/lib/data/services/live_socket.dart)

### Sign-in

- **Passwords** are hashed with BCrypt (cost 12). Wrong emails take as long to check as wrong passwords, and the answer is the same, so accounts can't be discovered.
- **Access tokens** are JWTs signed with HS256 (`JWT_SECRET`), valid for 15 minutes, checked by Spring Security's resource server. They carry the user id, role and name.
- **Refresh tokens** are random 256-bit values, stored only as SHA-256 hashes, valid for 30 days and **rotated on every use**. Presenting an already-used refresh token is treated as theft and ends that whole session family.
- **Google sign-in**: the web app shows Google's button; the server verifies the ID token's signature against Google's keys, plus issuer, expiry and audience (`GOOGLE_CLIENT_ID`).
- **Limits**: sign-in, sign-up, demo and reset requests are rate limited per IP and per email (429 when exceeded).
- **Roles**: `CUSTOMER`, `DRIVER`, `STAFF`, `ADMIN`. Customers only ever see their own orders and points (another customer's order id answers 404).

Code: [`TokenService.java`](../backend/src/main/java/com/jahez/api/auth/TokenService.java), [`SecurityConfig.java`](../backend/src/main/java/com/jahez/api/auth/SecurityConfig.java)

### Payments behind one interface

`CardProvider` has two implementations. The default is a built-in test processor: 4242 4242 4242 4242 is approved, a card ending in 0002 is declined and one ending in 9995 has no funds. The other is Lahza, a Palestinian gateway that settles in shekels, written against its hosted checkout and switched on with `PAYMENTS_PROVIDER=lahza`. It is covered by tests with a fake server but has not been run with live keys.

The app checks the card number and expiry on the device and sends only a token. A declined card creates no order and gives back any points used. Cash stays due until the food is handed over. Every charge and refund is written to the `payments` table.

Code: [`payments/`](../backend/src/main/java/com/jahez/api/payments)

### AI that can't invent a dish

The ordering assistant gets two tools, `search_menu` and `add_to_bag`. Every item id it returns is checked against the menu, and sold-out dishes are left out, before the app shows an "Add to bag" button. The customer always confirms. The server caps the number of AI calls per minute, and the key never reaches the app.

When there is no key, or a call fails or hits the cap, the same features answer from bilingual rules, and the app says which one answered.

Code: [`AiService.java`](../backend/src/main/java/com/jahez/api/ai/AiService.java), [`MenuRules.java`](../backend/src/main/java/com/jahez/api/ai/MenuRules.java)

### Real streets, no routing service at runtime

Delivery routes were traced once along Beit Jala's streets with OSRM on OpenStreetMap data and saved in [`beit-jala.json`](../backend/src/main/resources/streets/beit-jala.json) by the scripts in [`tools/streets/`](../tools/streets). The API works out the driver's position, heading and street name from that file. When a signed-in driver shares their phone's location, that replaces the simulated position.

### Plain SQL with migrations

Queries use Spring's `JdbcClient`, and the schema is a list of Flyway migrations in [`db/migration`](../backend/src/main/resources/db/migration). Without a `DATABASE_URL` the API starts on in-memory H2, so the project runs with no setup.

### A link that always opens

The API runs on a free plan that sleeps. If it can't be reached, the app switches to an in-memory copy of the same rules and shows a banner saying so.

### Embroidery as the visual language

Progress bars, order timelines and the loyalty card border are drawn as Palestinian cross-stitch (tatreez) with `CustomPainter`, in [`tatreez.dart`](../app/lib/ui/core/tatreez.dart). Motion is turned off when the operating system asks for reduced motion.

## Known limits

- Sign-in rate limits and open sockets are kept in memory, which is right for one server. Several servers would need a shared store such as Redis.
- Access tokens keep working for up to 15 minutes after "sign out all devices".
- The free API host takes up to a minute to wake up.
- No real money moves in the demo.
