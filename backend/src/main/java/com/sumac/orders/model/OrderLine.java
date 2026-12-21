package com.sumac.orders.model;

import java.math.BigDecimal;

public record OrderLine(String menuItemId, String nameEn, String nameAr, String emoji,
                        int quantity, BigDecimal unitPrice, BigDecimal lineTotal) {}
