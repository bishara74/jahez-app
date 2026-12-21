package com.sumac.orders.service;

public class BadRequestException extends RuntimeException {
    public BadRequestException(String message) { super(message); }
}
