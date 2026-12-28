# LiteAV looks up Java classes and methods by name during JNI_OnLoad.
# AtomicXCore also dispatches Flutter calls through its native bridge.
-keep class com.tencent.liteav.** { *; }
-keep class com.tencent.trtc.** { *; }
-keep class com.tencent.rtmp.** { *; }
-keep class com.tencent.live2.** { *; }
-keep class io.trtc.tuikit.atomicxcore.** { *; }
-keep class com.tencent.cloud.tuikit.engine.** { *; }
