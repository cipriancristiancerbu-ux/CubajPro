# Reguli R8 pentru build-ul release.
#
# WorkManager (adus de Google Mobile Ads) își creează baza de date Room prin reflecție
# (WorkDatabase_Impl). Dacă R8 redenumește sau elimină clasa, aplicația se închide la pornire:
#   "Failed to create an instance of androidx.work.impl.WorkDatabase"
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.impl.** extends androidx.room.RoomDatabase { *; }
-keep class androidx.startup.** { *; }
-keep class * implements androidx.startup.Initializer { <init>(); }
