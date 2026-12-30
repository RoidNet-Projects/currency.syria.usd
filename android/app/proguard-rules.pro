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

# R8 full mode stripped WorkDatabase_Impl: release crashed at process
# start in InitializationProvider (emulator run 52834415999). Keep the
# reflective Room/WorkManager/Startup surfaces.
-keep class androidx.work.** { *; }
-keep class androidx.room.** { *; }
-keep class androidx.startup.** { *; }
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class com.google.firebase.** { *; }
-dontwarn androidx.work.**
-dontwarn androidx.room.**
