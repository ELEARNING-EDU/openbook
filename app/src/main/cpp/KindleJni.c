#include <jni.h>
#include <string.h>
#include "OpenBookKindle.h"

typedef struct { JNIEnv *env; jobject thread; jmethodID interrupted; } Cancellation;
static int is_cancelled(void *opaque) {
    Cancellation *c=(Cancellation *)opaque;
    return (*c->env)->CallBooleanMethod(c->env,c->thread,c->interrupted)==JNI_TRUE;
}
JNIEXPORT jint JNICALL Java_com_elearning_openbook_formats_KindleNative_decodeNative(
    JNIEnv *env, jobject receiver, jbyteArray source, jbyteArray directory) {
    (void) receiver;
    jsize sl=(*env)->GetArrayLength(env,source), dl=(*env)->GetArrayLength(env,directory);
    if(sl<=0 || sl>=4096 || dl<=0 || dl>=4096) return 2;
    char s[4096],d[4096];
    (*env)->GetByteArrayRegion(env,source,0,sl,(jbyte *)s);
    (*env)->GetByteArrayRegion(env,directory,0,dl,(jbyte *)d);
    if((*env)->ExceptionCheck(env)) return 2;
    s[sl]=0;d[dl]=0;
    if(memchr(s,0,(size_t)sl) || memchr(d,0,(size_t)dl)) return 2;
    jclass thread_class=(*env)->FindClass(env,"java/lang/Thread");
    if(!thread_class) return 2;
    jmethodID current=(*env)->GetStaticMethodID(env,thread_class,"currentThread","()Ljava/lang/Thread;");
    jmethodID interrupted=(*env)->GetMethodID(env,thread_class,"isInterrupted","()Z");
    if(!current || !interrupted) { (*env)->DeleteLocalRef(env,thread_class); return 2; }
    jobject thread=(*env)->CallStaticObjectMethod(env,thread_class,current);
    if(!thread) { (*env)->DeleteLocalRef(env,thread_class); return 2; }
    Cancellation cancellation={env,thread,interrupted};
    jint result=ob_kindle_decode_controlled(s,d,is_cancelled,&cancellation);
    (*env)->DeleteLocalRef(env,thread);
    (*env)->DeleteLocalRef(env,thread_class);
    return result;
}
