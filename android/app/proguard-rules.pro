-keep class com.huawei.** { *; }
-dontwarn com.huawei.**
-keep class org.conscrypt.** { *; }
-dontwarn org.conscrypt.**

# Google Mobile Ads
-keep class com.google.android.gms.ads.** { *; }
-dontwarn com.google.android.gms.ads.**

# Unity Ads Mediation
-keep class com.unity3d.ads.** { *; }
-dontwarn com.unity3d.ads.**
-keep class com.google.ads.mediation.unity.** { *; }
-dontwarn com.google.ads.mediation.unity.**
