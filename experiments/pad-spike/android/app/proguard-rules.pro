# Spike S3 finding: with R8 in release mode, androidx.work (pulled in by
# com.google.android.play:asset-delivery) crashes at startup because the
# Room-generated WorkDatabase_Impl is removed. Keep Room database implementations.
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
