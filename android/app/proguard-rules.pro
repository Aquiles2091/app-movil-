# ML Kit abre el lector de códigos por reflexión. En la APK de publicación,
# R8 quitaba los constructores de estas clases y la cámara fallaba al escanear.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_barcode.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_barcode_bundled.** { *; }
-keep class com.google.android.libraries.barhopper.** { *; }
-keep class com.google.firebase.components.** { *; }
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    <init>();
}
-keep class dev.steenbakker.mobile_scanner.** { *; }
