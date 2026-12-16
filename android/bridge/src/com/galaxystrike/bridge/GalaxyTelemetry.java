package com.galaxystrike.bridge;

import android.content.Context;
import android.content.SharedPreferences;
import android.os.Bundle;

import com.google.firebase.FirebaseApp;
import com.google.firebase.analytics.FirebaseAnalytics;
import com.google.firebase.crashlytics.FirebaseCrashlytics;

import org.json.JSONException;
import org.json.JSONObject;

import java.util.EnumMap;
import java.util.Set;

final class GalaxyTelemetry {
    private static final Set<String> ALLOWED_EVENTS = Set.of(
        "gs_level_start", "gs_level_complete", "gs_level_fail", "gs_store_open", "gs_offer_view",
        "gs_purchase_start", "gs_purchase_result", "gs_rewarded_request", "gs_rewarded_availability",
        "gs_rewarded_complete", "gs_reward_granted", "gs_ship_upgrade", "gs_ad_shown");
    private static final Set<String> ALLOWED_FIELDS = Set.of(
        "level", "ship", "mode", "stars", "seconds", "saved", "source", "offer", "state",
        "placement", "coins", "materials", "crystals", "crates", "track", "rank");

    private GalaxyTelemetry() {}

    static boolean available(Context context) {
        return !FirebaseApp.getApps(context).isEmpty();
    }

    private static SharedPreferences preferences(Context context) {
        return context.getSharedPreferences("galaxy_telemetry_consent", Context.MODE_PRIVATE);
    }

    static boolean analyticsEnabled(Context context) {
        return preferences(context).getBoolean("analytics", false);
    }

    static boolean crashReportsEnabled(Context context) {
        return preferences(context).getBoolean("crashes", false);
    }

    static void setConsent(Context context, boolean analytics, boolean crashes) {
        if (!available(context)) return;
        boolean wasEnabled = analyticsEnabled(context);
        preferences(context).edit().putBoolean("analytics", analytics).putBoolean("crashes", crashes).apply();
        FirebaseAnalytics instance = FirebaseAnalytics.getInstance(context);
        EnumMap<FirebaseAnalytics.ConsentType, FirebaseAnalytics.ConsentStatus> consent =
            new EnumMap<>(FirebaseAnalytics.ConsentType.class);
        consent.put(FirebaseAnalytics.ConsentType.ANALYTICS_STORAGE, analytics
            ? FirebaseAnalytics.ConsentStatus.GRANTED : FirebaseAnalytics.ConsentStatus.DENIED);
        consent.put(FirebaseAnalytics.ConsentType.AD_STORAGE, FirebaseAnalytics.ConsentStatus.DENIED);
        consent.put(FirebaseAnalytics.ConsentType.AD_USER_DATA, FirebaseAnalytics.ConsentStatus.DENIED);
        consent.put(FirebaseAnalytics.ConsentType.AD_PERSONALIZATION, FirebaseAnalytics.ConsentStatus.DENIED);
        if (!analytics) instance.setAnalyticsCollectionEnabled(false);
        instance.setConsent(consent);
        if (analytics) instance.setAnalyticsCollectionEnabled(true);
        else if (wasEnabled) instance.resetAnalyticsData();
        FirebaseCrashlytics crashlytics = FirebaseCrashlytics.getInstance();
        crashlytics.setCrashlyticsCollectionEnabled(crashes);
        if (!crashes) crashlytics.deleteUnsentReports();
    }

    static boolean recordTestReport(Context context) {
        if (!available(context) || !crashReportsEnabled(context)) return false;
        FirebaseCrashlytics.getInstance().recordException(
            new IllegalStateException("Galaxy Strike QA: Crashlytics test report"));
        return true;
    }

    static void log(Context context, String name, String parameters) {
        if (!ALLOWED_EVENTS.contains(name) || parameters == null || parameters.length() > 4096
                || !available(context) || !analyticsEnabled(context)) return;
        try {
            JSONObject json = new JSONObject(parameters);
            Bundle event = new Bundle();
            for (String field : ALLOWED_FIELDS) {
                Object value = json.opt(field);
                if (value instanceof Boolean flag) event.putLong(field, flag ? 1 : 0);
                else if (value instanceof Number count && Double.isFinite(count.doubleValue())) {
                    event.putLong(field, count.longValue());
                } else if (value instanceof String text && text.matches("[a-zA-Z0-9_]{1,60}")) {
                    event.putString(field, text);
                }
            }
            FirebaseAnalytics.getInstance(context).logEvent(name, event);
        } catch (JSONException ignored) {
            // Invalid bridge payloads must not disrupt gameplay.
        }
    }
}
