-- V2: accounts. A user's id is also their customers.id, so loyalty and orders keep working unchanged.
create table users (
    id             varchar(64)  primary key,
    email          varchar(254) unique,
    name           varchar(100) not null,
    password_hash  varchar(100),
    google_sub     varchar(64)  unique,
    role           varchar(16)  not null,
    demo           boolean      not null default false,
    email_verified boolean      not null default false,
    created_at     timestamp with time zone not null
);

-- Opaque refresh tokens, stored only as SHA-256 hashes. Each use rotates the token;
-- presenting a rotated (revoked) token again revokes the whole family.
create table refresh_tokens (
    token_hash  varchar(64) primary key,
    user_id     varchar(64) not null references users(id),
    family      varchar(36) not null,
    created_at  timestamp with time zone not null,
    expires_at  timestamp with time zone not null,
    revoked_at  timestamp with time zone
);
create index refresh_tokens_user on refresh_tokens(user_id);
create index refresh_tokens_family on refresh_tokens(family);

create table password_resets (
    token_hash  varchar(64) primary key,
    user_id     varchar(64) not null references users(id),
    expires_at  timestamp with time zone not null,
    used_at     timestamp with time zone
);
