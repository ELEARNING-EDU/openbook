#include "OpenBookKindle.h"
#include "OBAlloc.h"
#include <stdio.h>
static int calls=0, limit=0;
static int stop(void *unused) { (void)unused; return ++calls>limit; }
int main(int argc,char **argv) {
    if(argc!=4) return 2;
    limit=atoi(argv[3]);
    int result=ob_kindle_decode_controlled(argv[1],argv[2],stop,NULL);
    printf("result=%d live=%zu calls=%d\n",result,ob_memory_live(),calls);
    return (result==6 || result==0)?0:1;
}
