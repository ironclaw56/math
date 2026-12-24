# Ads wala startup crash
-keep class androidx.work.impl.WorkDatabase_Impl { <init>(); }

# Notifications ke liye ehtiyat
-keepattributes Signature
-keep class com.dexterous.** { *; }
-keep class * extends com.google.gson.reflect.TypeToken
