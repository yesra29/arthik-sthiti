# WorkManager 2.10.0 creates its Room database reflectively, through the
# generated class's no-argument constructor
# (androidx.room.Room.getGeneratedImplementation -> Class.newInstance).
# room-runtime 2.6.1's own consumer rule only keeps the class, so R8 removes
# the constructor as unused and the app dies at start-up inside
# androidx.startup.InitializationProvider:
#   NoSuchMethodException: androidx.work.impl.WorkDatabase_Impl.<init> []
# Arthik Sthiti has no other Room database, so this one rule is all that is needed.
-keepclassmembers class androidx.work.impl.WorkDatabase_Impl {
    <init>();
}
