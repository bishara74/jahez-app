-- V4: paying for orders. Card payments go through a provider (a built-in test provider, or Lahza);
-- cash is collected at the counter or by the driver.
alter table orders add column payment_method varchar(10) not null default 'CASH';
alter table orders add column payment_status varchar(12) not null default 'DUE';
alter table orders add column payment_ref varchar(80);
alter table orders add column card_brand varchar(20);
alter table orders add column card_last4 varchar(4);

-- Orders from before payments existed were settled in cash.
update orders set payment_status = 'PAID' where status in ('PICKED_UP', 'DELIVERED');
update orders set payment_status = 'REFUNDED' where status = 'CANCELLED';

-- Every money movement, for the receipt and for reconciling with the provider.
create table payments (
    id         varchar(40)   primary key,
    order_id   varchar(20)   not null,
    provider   varchar(20)   not null,
    kind       varchar(10)   not null,
    amount     numeric(10,2) not null,
    status     varchar(12)   not null,
    reference  varchar(80),
    created_at timestamp with time zone not null
);
create index payments_order on payments (order_id);
