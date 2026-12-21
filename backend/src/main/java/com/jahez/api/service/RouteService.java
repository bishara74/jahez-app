package com.jahez.api.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.jahez.api.model.GeoPoint;
import com.jahez.api.model.StreetName;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.io.InputStream;
import java.io.UncheckedIOException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;

/**
 * Driving routes for deliveries. Routes from the Beit Jala branch follow real streets: they were
 * traced once from OpenStreetMap with OSRM (see tools/streets) and ship in
 * resources/streets/beit-jala.json, so the server never calls a routing API at runtime.
 * Any other branch/address pair gets a generated street-like path instead.
 */
@Service
public class RouteService {

    /** A street the route follows from {@code atMetres} along it. */
    record Street(double atMetres, StreetName name) {}

    record Traced(List<GeoPoint> points, List<Street> streets) {}

    private final Map<String, Traced> traced = new HashMap<>();

    public RouteService() {
        try (InputStream in = getClass().getResourceAsStream("/streets/beit-jala.json")) {
            if (in == null) return;
            JsonNode root = new ObjectMapper().readTree(in);
            for (JsonNode r : root.get("routes")) {
                List<GeoPoint> pts = new ArrayList<>();
                for (JsonNode p : r.get("points")) pts.add(new GeoPoint(p.get(0).asDouble(), p.get(1).asDouble()));
                List<Street> streets = new ArrayList<>();
                for (JsonNode st : r.get("streets")) {
                    streets.add(new Street(st.get("at").asDouble(), new StreetName(st.get("en").asText(), st.get("ar").asText())));
                }
                traced.put(key(r.get("branchId").asText(), r.get("addressId").asText()), new Traced(pts, streets));
            }
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }
    }

    private static String key(String branchId, String addressId) {
        return branchId + ">" + addressId;
    }

    /** The real street route when one was traced for this pair, otherwise a generated one. */
    public List<GeoPoint> route(String branchId, String addressId, GeoPoint from, GeoPoint to, long seed) {
        Traced t = traced.get(key(branchId, addressId));
        return t != null ? t.points() : route(from, to, seed);
    }

    /** The street the driver is on at {@code progress} (0..1), or null when the route is generated. */
    public StreetName street(String branchId, String addressId, double progress) {
        Traced t = traced.get(key(branchId, addressId));
        if (t == null || t.streets().isEmpty()) return null;
        double at = Math.max(0, Math.min(1, progress)) * length(t.points());
        StreetName current = t.streets().get(0).name();
        for (Street s : t.streets()) {
            if (s.atMetres() <= at) current = s.name();
        }
        return current;
    }

    static double length(List<GeoPoint> route) {
        double total = 0;
        for (int i = 0; i < route.size() - 1; i++) total += metres(route.get(i), route.get(i + 1));
        return total;
    }

    /** A generated street-like path: alternating north-south and east-west legs with a little jitter. */
    public List<GeoPoint> route(GeoPoint from, GeoPoint to, long seed) {
        Random rnd = new Random(seed);
        int legs = 6;
        List<GeoPoint> corners = new ArrayList<>();
        corners.add(from);
        double lat = from.lat(), lng = from.lng();
        for (int i = 1; i < legs; i++) {
            double t = (double) i / legs;
            double targetLat = from.lat() + (to.lat() - from.lat()) * t;
            double targetLng = from.lng() + (to.lng() - from.lng()) * t;
            double wobble = 0.0006 * (rnd.nextDouble() - 0.5);
            if (i % 2 == 1) {
                lat = targetLat + wobble;  // move north/south first
            } else {
                lng = targetLng + wobble;  // then east/west
            }
            corners.add(new GeoPoint(lat, lng));
        }
        corners.add(new GeoPoint(to.lat(), lng));
        corners.add(to);
        return densify(corners, 12);
    }

    private static List<GeoPoint> densify(List<GeoPoint> pts, int perLeg) {
        List<GeoPoint> out = new ArrayList<>();
        for (int i = 0; i < pts.size() - 1; i++) {
            GeoPoint a = pts.get(i), b = pts.get(i + 1);
            for (int k = 0; k < perLeg; k++) {
                double t = (double) k / perLeg;
                out.add(new GeoPoint(a.lat() + (b.lat() - a.lat()) * t, a.lng() + (b.lng() - a.lng()) * t));
            }
        }
        out.add(pts.get(pts.size() - 1));
        return out;
    }

    /** Distance in metres (haversine). */
    public static double metres(GeoPoint a, GeoPoint b) {
        double r = 6_371_000;
        double dLat = Math.toRadians(b.lat() - a.lat());
        double dLng = Math.toRadians(b.lng() - a.lng());
        double h = Math.sin(dLat / 2) * Math.sin(dLat / 2)
                + Math.cos(Math.toRadians(a.lat())) * Math.cos(Math.toRadians(b.lat()))
                * Math.sin(dLng / 2) * Math.sin(dLng / 2);
        return 2 * r * Math.asin(Math.sqrt(h));
    }

    public record Position(GeoPoint point, double heading) {}

    /** Point at fraction [0,1] of the route's length, with compass heading in degrees. */
    public static Position along(List<GeoPoint> route, double fraction) {
        double total = 0;
        for (int i = 0; i < route.size() - 1; i++) total += metres(route.get(i), route.get(i + 1));
        double target = Math.max(0, Math.min(1, fraction)) * total;
        for (int i = 0; i < route.size() - 1; i++) {
            GeoPoint a = route.get(i), b = route.get(i + 1);
            double seg = metres(a, b);
            if (target <= seg || i == route.size() - 2) {
                double t = seg == 0 ? 0 : Math.min(1, target / seg);
                GeoPoint p = new GeoPoint(a.lat() + (b.lat() - a.lat()) * t, a.lng() + (b.lng() - a.lng()) * t);
                return new Position(p, heading(a, b));
            }
            target -= seg;
        }
        GeoPoint last = route.get(route.size() - 1);
        return new Position(last, 0);
    }

    static double heading(GeoPoint a, GeoPoint b) {
        double y = Math.sin(Math.toRadians(b.lng() - a.lng())) * Math.cos(Math.toRadians(b.lat()));
        double x = Math.cos(Math.toRadians(a.lat())) * Math.sin(Math.toRadians(b.lat()))
                - Math.sin(Math.toRadians(a.lat())) * Math.cos(Math.toRadians(b.lat()))
                * Math.cos(Math.toRadians(b.lng() - a.lng()));
        return (Math.toDegrees(Math.atan2(y, x)) + 360) % 360;
    }
}
