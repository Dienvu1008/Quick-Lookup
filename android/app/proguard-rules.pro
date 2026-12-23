# Play Asset Delivery depends on androidx.work, whose Room database class is
# created by reflection. Without these rules R8 removes it and release builds
# crash at start (spike S3, 2026-12-22).
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
