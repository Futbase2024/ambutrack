# flutter_local_notifications usa Gson + TypeToken para guardar/leer las
# notificaciones programadas. Sin estas reglas, R8 elimina la firma genérica
# y en release falla con "Missing type parameter" (cancel / zonedSchedule).
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep public class * implements java.lang.reflect.Type
-keep class com.dexterous.** { *; }
