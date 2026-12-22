package com.jahez.api.manager;

import com.jahez.api.manager.Dashboard.*;
import com.jahez.api.model.Branch;
import com.jahez.api.service.BadRequestException;
import com.jahez.api.service.CatalogService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.function.ToLongFunction;

/** Adds up orders into sales, top dishes and delivery times. */
@Service
public class DashboardService {

    /** Days start at midnight where the branches are. */
    static final ZoneId ZONE = ZoneId.of("Asia/Hebron");
    /** Whole weeks, so a period and the one before it hold the same weekdays. */
    private static final List<Integer> PERIODS = List.of(7, 28, 84);
    private static final int[] BANDS = {0, 20, 30, 40, 50};

    private final SalesStore store;
    private final SampleSales sample;
    private final CatalogService catalog;
    private final Clock clock;

    @Autowired
    DashboardService(SalesStore store, SampleSales sample, CatalogService catalog) {
        this(store, sample, catalog, Clock.systemUTC());
    }

    DashboardService(SalesStore store, SampleSales sample, CatalogService catalog, Clock clock) {
        this.store = store;
        this.sample = sample;
        this.catalog = catalog;
        this.clock = clock;
    }

    /** With sample data, mixes made-up history under the real orders, for demo managers. */
    public Dashboard summary(int days, String branchId, boolean withSample) {
        if (!PERIODS.contains(days)) throw new BadRequestException("Choose 7, 28 or 84 days");
        if (branchId != null && !catalog.branchExists(branchId)) {
            throw new BadRequestException("Unknown branch: " + branchId);
        }
        Instant now = clock.instant();
        ZonedDateTime local = now.atZone(ZONE);
        LocalDate today = local.toLocalDate();
        LocalDate first = today.minusDays(days - 1L);
        LocalDate previousFirst = first.minusDays(days);
        Instant start = first.atStartOfDay(ZONE).toInstant();
        Instant previousEnd = local.minusDays(days).toInstant();

        List<Sale> all = new ArrayList<>();
        for (Sale s : store.since(previousFirst.atStartOfDay(ZONE).toInstant())) {
            // Demo deliveries run on a sped-up clock (a minute or so door to door), which would sink a real average.
            all.add(withSample ? new Sale(s.branchId(), s.placedAt(), s.total(), s.cancelled(), s.dishes(), null) : s);
        }
        if (withSample) all.addAll(sample.between(previousFirst, now, ZONE));
        if (branchId != null) all.removeIf(s -> !s.branchId().equals(branchId));

        List<Sale> current = all.stream().filter(s -> !s.placedAt().isBefore(start)).toList();
        List<Sale> previous = all.stream().filter(s -> !s.placedAt().isAfter(previousEnd)).toList();
        return new Dashboard(days, first, today, now, withSample, totals(current), totals(previous),
                daily(current, first, days), dishes(current), delivery(current), delivery(previous),
                branches(current, branchId));
    }

    private static Totals totals(List<Sale> sales) {
        List<Sale> kept = kept(sales);
        return new Totals(sum(kept), kept.size(), sales.size() - kept.size());
    }

    private static List<Sale> kept(List<Sale> sales) {
        return sales.stream().filter(s -> !s.cancelled()).toList();
    }

    private static BigDecimal sum(List<Sale> sales) {
        return sales.stream().map(Sale::total).reduce(BigDecimal.ZERO, BigDecimal::add);
    }

    private static List<Day> daily(List<Sale> sales, LocalDate first, int days) {
        Map<LocalDate, List<Sale>> byDay = new HashMap<>();
        for (Sale s : kept(sales)) {
            byDay.computeIfAbsent(s.placedAt().atZone(ZONE).toLocalDate(), d -> new ArrayList<>()).add(s);
        }
        List<Day> out = new ArrayList<>();
        for (int i = 0; i < days; i++) {
            LocalDate date = first.plusDays(i);
            List<Sale> list = byDay.getOrDefault(date, List.of());
            out.add(new Day(date, sum(list), list.size()));
        }
        return out;
    }

    private static List<DishSales> dishes(List<Sale> sales) {
        Map<String, DishSales> byId = new HashMap<>();
        for (Sale s : kept(sales)) {
            for (Sale.Dish d : s.dishes()) {
                byId.merge(d.menuItemId(),
                        new DishSales(d.menuItemId(), d.nameEn(), d.nameAr(), d.emoji(), d.quantity(), d.amount()),
                        (a, b) -> new DishSales(a.menuItemId(), a.nameEn(), a.nameAr(), a.emoji(),
                                a.quantity() + b.quantity(), a.sales().add(b.sales())));
            }
        }
        return byId.values().stream().sorted(Comparator.comparingInt(DishSales::quantity)
                .thenComparing(DishSales::sales).reversed().thenComparing(DishSales::menuItemId)).toList();
    }

    private static Delivery delivery(List<Sale> sales) {
        List<Sale.Trip> trips = sales.stream().map(Sale::trip).filter(t -> t != null)
                .sorted(Comparator.comparingLong(Sale.Trip::total)).toList();
        int[] counts = new int[BANDS.length];
        for (Sale.Trip t : trips) {
            int band = BANDS.length - 1;
            while (t.total() < BANDS[band] * 60L) band--;
            counts[band]++;
        }
        List<Band> bands = new ArrayList<>();
        for (int i = 0; i < BANDS.length; i++) {
            bands.add(new Band(BANDS[i], i + 1 < BANDS.length ? BANDS[i + 1] : null, counts[i]));
        }
        long kitchen = average(trips, Sale.Trip::kitchen);
        long waiting = average(trips, Sale.Trip::waiting);
        long driving = average(trips, Sale.Trip::driving);
        long nineInTen = trips.isEmpty() ? 0 : trips.get((int) Math.ceil(trips.size() * 0.9) - 1).total();
        return new Delivery(trips.size(), kitchen + waiting + driving, nineInTen, kitchen, waiting, driving, bands);
    }

    private static long average(List<Sale.Trip> trips, ToLongFunction<Sale.Trip> stage) {
        return Math.round(trips.stream().mapToLong(stage).average().orElse(0));
    }

    private List<BranchSales> branches(List<Sale> sales, String only) {
        return catalog.branches().stream().map(Branch::id).filter(id -> only == null || only.equals(id)).map(id -> {
            List<Sale> list = kept(sales).stream().filter(s -> s.branchId().equals(id)).toList();
            return new BranchSales(id, sum(list), list.size(), delivery(list).average());
        }).sorted(Comparator.comparing(BranchSales::sales).reversed()).toList();
    }
}
