package com.galaxystrike.bridge;

import android.app.Activity;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;

import com.google.android.gms.ads.AdError;
import com.google.android.gms.ads.AdRequest;
import com.google.android.gms.ads.FullScreenContentCallback;
import com.google.android.gms.ads.LoadAdError;
import com.google.android.gms.ads.MobileAds;
import com.google.android.gms.ads.interstitial.InterstitialAd;
import com.google.android.gms.ads.interstitial.InterstitialAdLoadCallback;
import com.google.android.gms.ads.rewarded.RewardedAd;
import com.google.android.gms.ads.rewarded.RewardedAdLoadCallback;
import com.google.android.ump.ConsentDebugSettings;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.UserMessagingPlatform;

final class FullscreenAds {
    private static final String SAMPLE_REWARDED = "ca-app-pub-3940256099942544/5224354917";
    private static final String SAMPLE_INTERSTITIAL = "ca-app-pub-3940256099942544/1033173712";
    private static final long CACHE_LIFETIME_MS = 50 * 60_000;
    private static final long LOAD_TIMEOUT_MS = 15_000;
    private static final long RETRY_START_MS = 60_000;
    private static final long RETRY_MAX_MS = 5 * 60_000;

    private final Activity activity;
    private final GalaxyCommercePlugin bridge;
    private final ConsentInformation consent;
    private final Handler ui = new Handler(Looper.getMainLooper());
    private String activeRequest = "";
    private String activeUnit = "";
    private boolean foreground = true;
    private boolean destroyed;
    private boolean updatingConsent;
    private boolean consentChecked;
    private boolean retryConsent;
    private long nextConsentRetry;
    private boolean initialized;
    private boolean initializing;
    private boolean presenting;
    private boolean consentFormPending;
    private InterstitialAd interstitial;
    private boolean loadingInterstitial;
    private RewardedAd warmedRewarded;
    private String warmedUnit = "";
    private long warmedAt;
    private boolean warmingRewarded;
    private int rewardGeneration;
    private int loadGeneration;
    private long loadedAt;
    private long retryAt;
    private long retryDelay = RETRY_START_MS;
    private final Runnable preload = this::preloadInterstitial;

    FullscreenAds(Activity activity, GalaxyCommercePlugin bridge) {
        this.activity = activity;
        this.bridge = bridge;
        this.consent = UserMessagingPlatform.getConsentInformation(activity);
    }

    void updateConsent() {
        if (destroyed || !foreground || busy() || (consentChecked && !retryConsent)
                || SystemClock.elapsedRealtime() < nextConsentRetry) return;
        updatingConsent = true;
        invalidateInterstitial();
        invalidateRewarded();
        bridge.adDiagnostic("", "consent_check");
        consent.requestConsentInfoUpdate(activity, consentParameters(), () -> {
            if (destroyed) return;
            consentFormPending = true;
            showConsentForm();
        }, error -> consentComplete("consent_error"));
    }

    private void showConsentForm() {
        if (!foreground || destroyed || !consentFormPending) return;
        consentFormPending = false;
        UserMessagingPlatform.loadAndShowConsentFormIfRequired(activity,
            error -> consentComplete(error == null ? "" : "consent_error"));
    }

    private ConsentRequestParameters consentParameters() {
        ConsentRequestParameters.Builder request = new ConsentRequestParameters.Builder();
        if (!GalaxyCommercePlugin.debuggable(activity)) return request.build();
        String device = GalaxyCommercePlugin.metadata(activity, "com.galaxystrike.ump_debug_device");
        String region = GalaxyCommercePlugin.metadata(activity, "com.galaxystrike.ump_debug_geography");
        int geography = switch (region) {
            case "eea" -> ConsentDebugSettings.DebugGeography.DEBUG_GEOGRAPHY_EEA;
            case "us" -> ConsentDebugSettings.DebugGeography.DEBUG_GEOGRAPHY_REGULATED_US_STATE;
            case "other" -> ConsentDebugSettings.DebugGeography.DEBUG_GEOGRAPHY_OTHER;
            default -> ConsentDebugSettings.DebugGeography.DEBUG_GEOGRAPHY_DISABLED;
        };
        if (!device.isEmpty() && geography != ConsentDebugSettings.DebugGeography.DEBUG_GEOGRAPHY_DISABLED) {
            request.setConsentDebugSettings(new ConsentDebugSettings.Builder(activity)
                .addTestDeviceHashedId(device).setDebugGeography(geography).build());
        }
        return request.build();
    }

    private void consentComplete(String status) {
        if (destroyed) return;
        updatingConsent = false;
        consentChecked = status.isEmpty() || "privacy_saved".equals(status) || consent.canRequestAds();
        retryConsent = "consent_error".equals(status);
        nextConsentRetry = retryConsent ? SystemClock.elapsedRealtime() + 3000 : 0;
        publishPrivacy(status);
        if (!status.isEmpty()) bridge.adDiagnostic("", status);
        bridge.adDiagnostic("", canRequestAds() ? "consent_available" : "consent_blocked");
        if (canRequestAds()) initializeAds();
    }

    void showPrivacy() {
        if (destroyed || !foreground || busy() || !privacyRequired() || bridge.billingBusy()) return;
        updatingConsent = true;
        invalidateInterstitial();
        invalidateRewarded();
        bridge.adDiagnostic("", "privacy_open");
        UserMessagingPlatform.showPrivacyOptionsForm(activity,
            error -> consentComplete(error == null ? "privacy_saved" : "privacy_error"));
    }

    void onPause() {
        activity.runOnUiThread(() -> {
            foreground = false;
            ui.removeCallbacks(preload);
            if (!activeRequest.isEmpty() && !presenting) finish(activeRequest, "background");
        });
    }

    void onResume() {
        activity.runOnUiThread(() -> {
            foreground = true;
            if (destroyed) return;
            publishPrivacy("");
            if (consentFormPending) {
                showConsentForm();
            } else if (retryConsent) {
                long wait = Math.max(0, nextConsentRetry - SystemClock.elapsedRealtime());
                ui.postDelayed(this::updateConsent, wait);
            } else if (!consentChecked) {
                updateConsent();
            } else {
                preloadInterstitial();
            }
        });
    }

    void close() {
        activity.runOnUiThread(() -> {
            destroyed = true;
            activeRequest = "";
            activeUnit = "";
            invalidateInterstitial();
            invalidateRewarded();
            ui.removeCallbacksAndMessages(null);
        });
    }

    private boolean privacyRequired() {
        return consent.getPrivacyOptionsRequirementStatus()
            == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED;
    }

    private void publishPrivacy(String state) {
        bridge.privacyChanged(privacyRequired(), state);
    }

    boolean busy() {
        return updatingConsent || !activeRequest.isEmpty();
    }

    private boolean canRequestAds() {
        return !destroyed && !updatingConsent && consentChecked && consent.canRequestAds();
    }

    private boolean canPresent() {
        return foreground && canRequestAds() && !activity.isFinishing() && !activity.isDestroyed()
            && !bridge.billingBusy();
    }

    void showRewarded(String requestId, String placement) {
        if (!activeRequest.isEmpty() || bridge.billingBusy()) {
            bridge.adResult(requestId, "busy");
            return;
        }
        if (destroyed || !foreground) {
            bridge.adResult(requestId, "background");
            return;
        }
        if (!canRequestAds()) {
            if (!consentChecked || retryConsent) updateConsent();
            bridge.adResult(requestId, "consent");
            return;
        }
        String unit = rewardedUnit(placement);
        if (unit.isEmpty()) {
            bridge.adResult(requestId, "unavailable");
            return;
        }
        activeRequest = requestId;
        activeUnit = unit;
        ui.postDelayed(() -> {
            if (requestId.equals(activeRequest) && !presenting) finish(requestId, "timeout");
        }, LOAD_TIMEOUT_MS);
        if (initialized) load(requestId, unit);
        else initializeAds();
    }

    private String rewardedUnit(String placement) {
        return switch (placement) {
            case "double", "revive", "bonus", "boss", "materials", "crystals", "crate", "wheel",
                    "challenge", "daily_double", "weekly_bonus" -> bridge.testAds() ? SAMPLE_REWARDED
                : GalaxyCommercePlugin.metadata(activity, "com.galaxystrike.rewarded_" + placement);
            default -> "";
        };
    }

    void warmRewarded(String placement) {
        String unit = rewardedUnit(placement);
        if (!initialized || !canPresent() || busy() || unit.isEmpty() || warmingRewarded
                || (warmedRewarded != null && unit.equals(warmedUnit)
                    && SystemClock.elapsedRealtime() - warmedAt < CACHE_LIFETIME_MS)) return;
        invalidateRewarded();
        warmingRewarded = true;
        int generation = rewardGeneration;
        ui.postDelayed(() -> {
            if (generation == rewardGeneration && warmingRewarded) invalidateRewarded();
        }, LOAD_TIMEOUT_MS);
        RewardedAd.load(activity, unit, new AdRequest.Builder().build(), new RewardedAdLoadCallback() {
            @Override
            public void onAdLoaded(RewardedAd ad) {
                if (generation != rewardGeneration) return;
                warmingRewarded = false;
                if (!foreground || !canRequestAds()) return;
                warmedRewarded = ad;
                warmedUnit = unit;
                warmedAt = SystemClock.elapsedRealtime();
            }

            @Override
            public void onAdFailedToLoad(LoadAdError error) {
                if (generation == rewardGeneration) warmingRewarded = false;
            }
        });
    }

    private void invalidateRewarded() {
        ++rewardGeneration;
        warmingRewarded = false;
        warmedRewarded = null;
        warmedUnit = "";
    }

    private void initializeAds() {
        if (initialized) {
            preloadInterstitial();
        } else if (!initializing) {
            initializing = true;
            bridge.adDiagnostic("", "sdk_initializing");
            new Thread(() -> MobileAds.initialize(activity.getApplicationContext(), status -> ui.post(() -> {
                if (destroyed) return;
                initializing = false;
                initialized = true;
                bridge.adDiagnostic("", "sdk_ready");
                if (!activeRequest.isEmpty()) load(activeRequest, activeUnit);
                else preloadInterstitial();
            })), "galaxy-ad-init").start();
        }
    }

    private void load(String id, String unit) {
        if (!id.equals(activeRequest)) return;
        if (!canPresent()) {
            finish(id, !foreground ? "background" : "unavailable");
            return;
        }
        if (warmedRewarded != null && unit.equals(warmedUnit)
                && SystemClock.elapsedRealtime() - warmedAt < CACHE_LIFETIME_MS) {
            RewardedAd ad = warmedRewarded;
            invalidateRewarded();
            bridge.adDiagnostic(id, "ready");
            display(id, ad);
            return;
        }
        bridge.adDiagnostic(id, "loading");
        RewardedAd.load(activity, unit, new AdRequest.Builder().build(), new RewardedAdLoadCallback() {
            @Override
            public void onAdFailedToLoad(LoadAdError error) {
                finish(id, error.getCode() == AdRequest.ERROR_CODE_NETWORK_ERROR ? "network_error" : "unavailable");
            }

            @Override
            public void onAdLoaded(RewardedAd ad) {
                if (!id.equals(activeRequest)) return;
                if (!canPresent()) {
                    finish(id, !foreground ? "background" : "unavailable");
                    return;
                }
                bridge.adDiagnostic(id, "ready");
                display(id, ad);
            }
        });
    }

    private void display(String id, RewardedAd ad) {
        presenting = true;
        // Grant on the earned callback and let the flight resume only after the ad closes.
        final class Completion {
            boolean earned;
            boolean closed;
        }
        Completion completion = new Completion();
        ad.setFullScreenContentCallback(new FullScreenContentCallback() {
            @Override
            public void onAdShowedFullScreenContent() {
                if (id.equals(activeRequest)) bridge.adDiagnostic(id, "showing");
            }

            @Override
            public void onAdDismissedFullScreenContent() {
                if (!id.equals(activeRequest)) return;
                completion.closed = true;
                bridge.adDiagnostic(id, "closed");
                if (completion.earned) finish(id, "rewarded");
                else ui.postDelayed(() -> finish(id, completion.earned ? "rewarded" : "cancelled"), 600);
            }

            @Override
            public void onAdFailedToShowFullScreenContent(AdError error) {
                finish(id, "unavailable");
            }
        });
        ad.show(activity, reward -> {
            if (!id.equals(activeRequest) || completion.earned) return;
            completion.earned = true;
            bridge.adDiagnostic(id, "earned");
            if (completion.closed) finish(id, "rewarded");
        });
    }

    void showInterstitial(String id) {
        if (busy() || !canPresent() || !hasFreshInterstitial()) {
            bridge.adResult(id, "unavailable");
            preloadInterstitial();
            return;
        }

        InterstitialAd ad = interstitial;
        interstitial = null;
        activeRequest = id;
        presenting = true;
        ad.setFullScreenContentCallback(new FullScreenContentCallback() {
            @Override
            public void onAdShowedFullScreenContent() {
                if (id.equals(activeRequest)) bridge.adDiagnostic(id, "showing");
            }

            @Override
            public void onAdDismissedFullScreenContent() {
                finish(id, "dismissed");
            }

            @Override
            public void onAdFailedToShowFullScreenContent(AdError error) {
                if (!id.equals(activeRequest)) return;
                scheduleRetry();
                finish(id, "unavailable");
            }
        });
        ad.show(activity);
    }

    private boolean hasFreshInterstitial() {
        return interstitial != null && SystemClock.elapsedRealtime() - loadedAt < CACHE_LIFETIME_MS;
    }

    private void preloadInterstitial() {
        if (!foreground || !canRequestAds() || !initialized || busy() || loadingInterstitial
                || hasFreshInterstitial()) return;
        long remaining = retryAt - SystemClock.elapsedRealtime();
        if (remaining > 0) {
            ui.removeCallbacks(preload);
            ui.postDelayed(preload, remaining);
            return;
        }
        String unit = bridge.testAds() ? SAMPLE_INTERSTITIAL
            : GalaxyCommercePlugin.metadata(activity, "com.galaxystrike.interstitial");
        if (unit.isEmpty()) return;
        interstitial = null;
        loadingInterstitial = true;
        int generation = ++loadGeneration;
        ui.postDelayed(() -> {
            if (loadingInterstitial && generation == loadGeneration) {
                invalidateInterstitial();
                scheduleRetry();
            }
        }, LOAD_TIMEOUT_MS);
        InterstitialAd.load(activity, unit, new AdRequest.Builder().build(), new InterstitialAdLoadCallback() {
            @Override
            public void onAdLoaded(InterstitialAd ad) {
                if (generation != loadGeneration) return;
                loadingInterstitial = false;
                if (!canRequestAds()) return;
                interstitial = ad;
                loadedAt = SystemClock.elapsedRealtime();
                retryDelay = RETRY_START_MS;
                retryAt = 0;
            }

            @Override
            public void onAdFailedToLoad(LoadAdError error) {
                if (generation != loadGeneration) return;
                loadingInterstitial = false;
                scheduleRetry();
            }
        });
    }

    private void invalidateInterstitial() {
        ++loadGeneration;
        loadingInterstitial = false;
        interstitial = null;
        ui.removeCallbacks(preload);
    }

    private void scheduleRetry() {
        retryAt = SystemClock.elapsedRealtime() + retryDelay;
        retryDelay = Math.min(retryDelay * 2, RETRY_MAX_MS);
        ui.removeCallbacks(preload);
        if (foreground && canRequestAds()) ui.postDelayed(preload, retryAt - SystemClock.elapsedRealtime());
    }

    private void finish(String id, String state) {
        if (!id.equals(activeRequest)) return;
        activeRequest = "";
        activeUnit = "";
        presenting = false;
        bridge.adResult(id, state);
        preloadInterstitial();
    }
}
