-keep class com.huawei.** { *; }
-dontwarn com.huawei.**
-keep class org.conscrypt.** { *; }
-dontwarn org.conscrypt.**

# Google Mobile Ads
-keep class com.google.android.gms.ads.** { *; }
-dontwarn com.google.android.gms.ads.**

# Unity Ads & Mediation
-keep class com.unity3d.ads.** { *; }
-keep class com.unity3d.services.** { *; }
-keep class com.google.ads.mediation.unity.** { *; }
-keep interface com.google.ads.mediation.unity.** { *; }
-keep class com.google.ads.mediation.admob.AdMobAdapter { *; }
-dontwarn com.unity3d.ads.**
-dontwarn com.unity3d.services.**
-dontwarn com.google.ads.mediation.unity.**
