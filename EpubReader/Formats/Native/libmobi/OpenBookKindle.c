#define OB_ALLOC_IMPLEMENTATION
#include "OBAlloc.h"
#include "OpenBookKindle.h"
#include "mobi.h"
#include <stdio.h>
#include <sys/stat.h>
#include <stdbool.h>
#include <stdint.h>
#include <limits.h>
#include <errno.h>

static uint32_t be32(const unsigned char *p) { return (uint32_t)p[0]<<24 | (uint32_t)p[1]<<16 | (uint32_t)p[2]<<8 | p[3]; }
static int put32(FILE *f, uint32_t n) { unsigned char p[4]={(unsigned char)(n>>24),(unsigned char)(n>>16),(unsigned char)(n>>8),(unsigned char)n}; return fwrite(p,1,4,f)==4; }
static int blob(FILE *f, const unsigned char *s, size_t n) { return n<=64u*1024u*1024u && put32(f,(uint32_t)n) && (!n || fwrite(s,1,n,f)==n); }
static int text(FILE *f, const char *s) { return blob(f,(const unsigned char *)(s?s:""),s?strlen(s):0); }
static int filepart(const char *dir, const char *name, const unsigned char *data, size_t size) {
    if(ob_memory_poll_cancellation()) return 0;
    char path[4096]; int n=snprintf(path,sizeof(path),"%s/%s",dir,name);
    if(n<=0 || (size_t)n>=sizeof(path)) return 0;
    FILE *f=fopen(path,"wb"); if(!f) return 0;
    int result=fwrite(data,1,size,f)==size;
    return fclose(f)==0 && result;
}
int ob_kindle_decode(const char *source, const char *directory) {
    return ob_kindle_decode_controlled(source,directory,NULL,NULL);
}
int ob_kindle_decode_controlled(const char *source, const char *directory, OBKindleCancellation callback, void *context) {
    if(callback && callback(context)) return 6;
    struct stat info;
    if (!source || !directory || stat(source,&info)!=0 || info.st_size<78) return 2;
    if ((uint64_t)info.st_size>256u*1024u*1024u) return 4;
    FILE *input=fopen(source,"rb"); if(!input) return 2;
    unsigned char header[78];
    if(fread(header,1,sizeof(header),input)!=sizeof(header) || (memcmp(header+60,"BOOKMOBI",8)!=0 && memcmp(header+60,"TEXtREAd",8)!=0)) { fclose(input); return 1; }
    unsigned count=((unsigned)header[76]<<8)|header[77];
    if (!count || count>10000) { fclose(input); return count?4:2; }
    uint32_t last=78u+8u*count;
    for(unsigned i=0;i<count;i++) {
        unsigned char record[8];
        if(fread(record,1,8,input)!=8) { fclose(input); return 2; }
        uint32_t offset=be32(record);
        if(offset<last || offset>(uint64_t)info.st_size) { fclose(input); return 2; }
        last=offset;
    }
    unsigned char first[8];
    if(fseek(input,78,SEEK_SET)!=0 || fread(first,1,8,input)!=8) { fclose(input); return 2; }
    uint32_t firstOffset=be32(first);
    unsigned char record0[16];
    if(fseek(input,firstOffset,SEEK_SET)!=0 || fread(record0,1,16,input)!=16) { fclose(input); return 2; }
    if(be32(record0+4)>64u*1024u*1024u) { fclose(input); return 4; }
    rewind(input); ob_memory_begin(); ob_memory_set_cancellation(callback, context);
    MOBIData *m=mobi_init(); MOBIRawml *raw=NULL;
    char *title=NULL,*author=NULL,*language=NULL;
    int code=2;
    if(!m) { int result=ob_memory_was_cancelled()?6:4; fclose(input); ob_memory_cleanup(); return result; }
    if(mobi_load_file(m,input)!=MOBI_SUCCESS) goto done;
    if(mobi_is_encrypted(m)) { code=3; goto done; }
    if(mobi_is_replica(m)) { code=5; goto done; }
    MOBIData *part=m;
    do {
        if(mobi_is_encrypted(part)) { code=3; goto done; }
        if(mobi_is_replica(part)) { code=5; goto done; }
        for(MOBIExthHeader *ex=part->eh;ex;ex=ex->next) {
            if(ex->tag==122 && ex->size>=4 && memcmp(ex->data,"true",4)==0) { code=5; goto done; }
        }
        part=part->next;
    } while(part && part!=m);
    raw=mobi_init_rawml(m); if(!raw) goto done;
    if(mobi_parse_rawml_opt(raw,m,true,false,true)!=MOBI_SUCCESS) goto done;
    title=mobi_meta_get_title(m); author=mobi_meta_get_author(m); language=mobi_meta_get_language(m);
    size_t total=0; unsigned parts=0,resources=0;
    for(MOBIPart *p=raw->markup;p;p=p->next) {
        if(++parts>10000 || p->size>64u*1024u*1024u || p->size>256u*1024u*1024u-total) { code=4; goto done; }
        total+=p->size;
    }
    MOBIPart *resourceGroups[2]={raw->resources,raw->flow?raw->flow->next:NULL};
    for(unsigned group=0;group<2;group++) for(MOBIPart *p=resourceGroups[group];p;p=p->next) {
        if(++resources>10000 || p->size>64u*1024u*1024u || p->size>256u*1024u*1024u-total) { code=4; goto done; }
        total+=p->size;
    }
    if(!parts) goto done;
    char manifest[4096]; int n=snprintf(manifest,sizeof(manifest),"%s/book.obk",directory);
    if(n<=0 || (size_t)n>=sizeof(manifest)) goto done;
    FILE *out=fopen(manifest,"wb"); if(!out) goto done;
    int ok=fwrite("OBK1",1,4,out)==4 && put32(out,mobi_is_kf8(m)?8:7) && text(out,title) && text(out,author) && text(out,language) && put32(out,parts) && put32(out,resources);
    for(MOBIPart *p=raw->markup;ok && p;p=p->next) {
        char name[100]; MOBIFileMeta meta=mobi_get_filemeta_by_type(p->type);
        snprintf(name,sizeof(name),"part%05zu.%s",p->uid,meta.extension);
        ok=text(out,name) && filepart(directory,name,p->data,p->size);
    }
    for(unsigned group=0;ok && group<2;group++) for(MOBIPart *p=resourceGroups[group];ok && p;p=p->next) {
        char name[100]; MOBIFileMeta meta=mobi_get_filemeta_by_type(p->type);
        if(p->type==T_OPF) snprintf(name,sizeof(name),"content.opf");
        else snprintf(name,sizeof(name),"%s%05zu.%s",group?"flow":"resource",p->uid,meta.extension);
        ok=text(out,name) && filepart(directory,name,p->data,p->size);
    }
    if(fclose(out)!=0) ok=0;
    if(ok) code=0;
done:
    ob_free(title); ob_free(author); ob_free(language);
    if(raw) mobi_free_rawml(raw);
    mobi_free(m); fclose(input);
    if(ob_memory_failed()) code=4;
    if(ob_memory_live()!=0) code=2;
    if(ob_memory_was_cancelled()) code=6;
    ob_memory_cleanup();
    return code;
}
