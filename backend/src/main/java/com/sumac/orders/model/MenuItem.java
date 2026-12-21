package com.sumac.orders.model;

import java.math.BigDecimal;
import java.util.List;

public record MenuItem(String id, String brandId, String category,
                       String nameEn, String nameAr, String descriptionEn, String descriptionAr,
                       BigDecimal price, String emoji, int calories, boolean popular, List<String> tags) {}
