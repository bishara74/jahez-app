-- V3: branch staff and drivers.
-- kitchen_manual: staff took over this order, so the kitchen no longer advances on a timer.
alter table orders add column kitchen_manual boolean not null default false;
-- The driver account that accepted the delivery (null: the simulated driver).
alter table orders add column driver_user_id varchar(64);
alter table orders add column driver_name varchar(60);

-- Items staff marked as sold out.
create table menu_availability (
    item_id    varchar(32) primary key,
    sold_out   boolean     not null,
    updated_by varchar(64),
    updated_at timestamp with time zone not null
);
