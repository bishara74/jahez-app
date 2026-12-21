-- V5: ratings, promo codes and in-app notifications.

-- One rating per finished order; it counts toward every dish in that order.
create table ratings (
    order_id    varchar(20)  primary key,
    customer_id varchar(64)  not null,
    stars       int          not null,
    comment     varchar(500),
    created_at  timestamp with time zone not null
);

create table promo_codes (
    code            varchar(24)   primary key,
    description_en  varchar(120)  not null,
    description_ar  varchar(120)  not null,
    percent_off     int           not null default 0,
    amount_off      numeric(10,2) not null default 0,
    free_delivery   boolean       not null default false,
    min_subtotal    numeric(10,2) not null default 0,
    first_order     boolean       not null default false,
    uses_per_customer int         not null default 1,
    expires_at      timestamp with time zone,
    active          boolean       not null default true
);

insert into promo_codes (code, description_en, description_ar, percent_off, amount_off, free_delivery, min_subtotal,
                         first_order, uses_per_customer)
values ('AHLAN15', '15% off your first order', 'خصم 15% على طلبك الأول', 15, 0, false, 0, true, 1),
       ('BEITJALA5', '₪5 off orders over ₪40', 'خصم 5 شيكل على الطلبات فوق 40 شيكل', 0, 5, false, 40, false, 3),
       ('FREEDELIVERY', 'Free delivery on any order', 'توصيل مجاني لأي طلب', 0, 0, true, 0, false, 2);

alter table orders add column promo_code varchar(24);
alter table orders add column promo_discount numeric(10,2) not null default 0;

create table notifications (
    id         varchar(40)  primary key,
    user_id    varchar(64)  not null,
    kind       varchar(20)  not null,
    title_en   varchar(120) not null,
    title_ar   varchar(120) not null,
    body_en    varchar(300) not null,
    body_ar    varchar(300) not null,
    order_id   varchar(20),
    read_at    timestamp with time zone,
    created_at timestamp with time zone not null
);
create index notifications_user on notifications (user_id, created_at);
