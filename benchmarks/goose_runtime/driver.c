/* Actual Pyib C runtime vs Goose runtime component prototypes. All variants
 * live in the same native/LTO binary. Python semantics are checked by the runner. */
#include "pyib_rt.h"
#include "kernels.h"
#include <assert.h>
#include <inttypes.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

/* These runtime symbols are in runtime_api.rs; csv.c doesn't expose a header. */
extern double pyib_csv_writer_new(double file_id);
extern void pyib_csv_write_row(double writer_id,double row_id,int32_t delim,int32_t quote);

int32_t *pyib_exc_codes = NULL;
double *pyib_exc_messages = NULL, *pyib_exc_args = NULL;
int32_t *pyib_exc_gens = NULL;
int32_t pyib_next_exc_id = 0;
const char *const pyib_exc_class_names[] = {"Exception"};
const int32_t pyib_exc_class_count = 1, pyib_user_class_count = 0;
const int32_t pyib_exc_parents[] = {-1};
const int32_t pyib_user_class_bases_offsets[] = {0}, pyib_user_class_bases[] = {0};
#define BASIS UINT64_C(14695981039346656037)
#define PRIME UINT64_C(1099511628211)
static uint64_t ns(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC,&t); return (uint64_t)t.tv_sec*1000000000+t.tv_nsec; }
static uint64_t bytes_hash(uint64_t h,const void *data,size_t n) { const uint8_t *p=data;for(size_t i=0;i<n;i++)h=(h^p[i])*PRIME;return h; }
uint64_t bridge_bits(double x) {uint64_t b;memcpy(&b,&x,8);return b;}
int32_t bridge_pin(double x,int32_t tag) {return pyib_gc_pin(x,tag);}
void bridge_unpin(int32_t pin) {pyib_gc_unpin(pin);}
uint64_t bridge_str_ptr(double x) {return (uint64_t)(uintptr_t)pyib_str_buffer(x);}
int64_t bridge_str_len(double x) {return pyib_str_length(x);}
double bridge_publish(sl_u8 bytes) {return pyib_str_new((const char *)bytes.data,(int32_t)bytes.len);}
uint64_t bridge_alloc(int64_t n) {assert(n>=0&&n<INT32_MAX);return(uint64_t)(uintptr_t)pyib_str_alloc((int32_t)n+1);}
int64_t bridge_copy_string(uint64_t b,int64_t off,double x) {int n=pyib_str_length(x);memcpy((char *)(uintptr_t)b+off,pyib_str_buffer(x),(size_t)n);return n;}
void bridge_copy_bytes(uint64_t b,int64_t off,sl_u8 bytes) {memcpy((char *)(uintptr_t)b+off,bytes.data,(size_t)bytes.len);}
double bridge_adopt(uint64_t b,int64_t n) {((char *)(uintptr_t)b)[n]=0;return pyib_str_adopt((char *)(uintptr_t)b,(int32_t)n);}
void bridge_write(double file,sl_u8 bytes) {double line=bridge_publish(bytes);pyib_file_write(file,line);}
void bridge_poll(void) {pyib_gc_safepoint();}
static void force_gc(void) {pyib_gc_allocated=pyib_gc_threshold;pyib_gc_safepoint();}
static void text_word(int64_t i,char *out) {
    memcpy(out,"item",4);memset(out+4,'0',12);
    int p=15;do{out[p--]=(char)('0'+i%10);i/=10;}while(i);
}
double bridge_ref_new(int64_t i) {char b[16];text_word(i,b);return pyib_str_new(b,16);}
uint64_t bridge_ref_score(double id) {const unsigned char *p=(const unsigned char *)pyib_str_buffer(id);int n=pyib_str_length(id);uint64_t h=BASIS;return bytes_hash(h,p,(size_t)n);}
static uint64_t value_hash(uint64_t h,double x,int tag) {uint64_t word=tag==PYIB_TAG_STRING?bridge_ref_score(x):bridge_bits(x);return ((h^(uint64_t)tag)*PRIME^word)*PRIME;}
static void scalar(int64_t i,int kind,double *x,int32_t *tag) {
    if(kind==1){*x=(double)i;*tag=PYIB_TAG_INT;return;}
    int k=(int)(i%10);*x=0;*tag=PYIB_TAG_NONE;
    if(k==5||k==6){*tag=PYIB_TAG_BOOL;*x=k==6;}
    else if(k==7||k==9){*tag=PYIB_TAG_INT;*x=k==7?(double)i:-(double)i;}
    else if(k==8){*tag=PYIB_TAG_FLOAT;*x=(double)i+.25;}
}
/* Same enum widths as Goose, with an exact-sized byte buffer and optional u32
 * index. References retain the same real Pyib handles and individual GC pins. */
typedef struct {uint8_t *data;uint32_t *offsets;size_t used;int64_t count;int32_t *pins;size_t pin_count;} Packed;
static void packed_put(Packed *p,double x,int32_t tag) {
    uint8_t k=tag==10?0:tag==1?(x!=0?2:1):tag==18?3:tag==0?4:tag==4?5:6;
    if(p->offsets)p->offsets[p->count]=(uint32_t)p->used;
    p->data[p->used++]=k;
    if(k>=3){memcpy(p->data+p->used,&x,8);p->used+=8;}
    if(k>=5&&p->pins)p->pins[p->pin_count++]=pyib_gc_pin(x,tag);
    p->count++;
}
static size_t packed_read(const uint8_t *p,double *x,int32_t *tag) {
    int k=p[0];*x=k==2?1:0;*tag=k==0?10:k<=2?1:k==3?18:k==4?0:k==5?4:5;
    if(k>=3)memcpy(x,p+1,8);
    return k>=3?9:1;
}
static void packed_clear(Packed *p) {
    for(size_t i=0;i<p->pin_count;i++)pyib_gc_unpin(p->pins[i]);
    free(p->data);free(p->offsets);free(p->pins);
}
/* Benchmark-only seam in a generated copy of collect.c. No production source
 * changes: mark_retained is the collector's existing callback visitor. */
static int trace_goose;
static Packed *trace_packed;
static void (*active_visitor)(void *,double,int32_t);
static void *active_context;
void bridge_visit_root(double value,int32_t tag){assert(active_visitor);active_visitor(active_context,value,tag);}
void bench_trace_roots(void (*visit)(void *,double,int32_t),void *context) {
    if(trace_goose){active_visitor=visit;active_context=context;runtime_visit_roots();active_visitor=NULL;}
    else if(trace_packed){for(size_t i=0;i<trace_packed->used;){double x;int32_t tag;i+=packed_read(trace_packed->data+i,&x,&tag);if(tag==4||tag==5)visit(context,x,tag);}}
}

static size_t packed_room(int64_t n,int kind) {
    if(kind==1)return(size_t)n*9;if(kind==2)return(size_t)n*9;
    size_t bytes=(size_t)(n/10)*34;
    for(int64_t i=n/10*10;i<n;i++)bytes+=i%10>=7?9:1;
    return bytes;
}
static inline __attribute__((always_inline)) uint64_t packed_hash(uint64_t h,const uint8_t *p) {
    /* The normalized decoder compiles better than a switch/jump table on this
     * target. Keep the faster control rather than presenting that slower form. */
    double x;int32_t tag;packed_read(p,&x,&tag);return value_hash(h,x,tag);
}

static uint64_t c_scan(int32_t id,Packed *p,int64_t n,int passes,int indexed) {
    uint64_t h=BASIS;
    /* Select a concrete hot loop before traversal, as each Goose entry does.
     * The runtime baseline accesses its existing payload/tag columns directly. */
    if(p){
        if(indexed){for(int pass=0;pass<passes;pass++)for(int64_t i=0;i<n;i++)h=packed_hash(h,p->data+p->offsets[(i*7919)%n]);}
        else{for(int pass=0;pass<passes;pass++){size_t pos=0;for(int64_t i=0;i<n;i++){int kind=p->data[pos];h=packed_hash(h,p->data+pos);pos+=kind>=3?9:1;}}}
    }else{
        const double *values=pyib_list_value_ptrs[id];const int32_t *tags=pyib_list_tag_ptrs[id];
        if(indexed){for(int pass=0;pass<passes;pass++)for(int64_t i=0;i<n;i++){int64_t k=(i*7919)%n;h=value_hash(h,values[k],tags[k]);}}
        else{for(int pass=0;pass<passes;pass++)for(int64_t i=0;i<n;i++)h=value_hash(h,values[i],tags[i]);}
    }
    return h;
}
static uint64_t c_filter(int32_t id,Packed *p,int64_t n,int passes) {
    uint64_t h=BASIS;
    if(p){
        uint8_t *scratch=malloc((size_t)(n/5+2)*9);
        for(int pass=0;pass<passes;pass++){
            size_t pos=0,used=0;
            for(int64_t i=0;i<n;i++){int k=p->data[pos];if(k==3){double x;memcpy(&x,p->data+pos+1,8);x=x*3+1;scratch[used++]=3;memcpy(scratch+used,&x,8);used+=8;}pos+=k>=3?9:1;}
            for(size_t i=0;i<used;i+=9){double x;memcpy(&x,scratch+i+1,8);h=value_hash(h,x,18);}
        }
        free(scratch);
    }else{
        const double *values=pyib_list_value_ptrs[id];const int32_t *tags=pyib_list_tag_ptrs[id];
        for(int pass=0;pass<passes;pass++){
            double out=pyib_list_new_reserved((int32_t)(n/5+2));
            for(int64_t i=0;i<n;i++)if(tags[i]==18)pyib_list_append(out,values[i]*3+1,18);
            int j=pyib_list_index(out);for(int i=0;i<pyib_list_lengths[j];i++)h=value_hash(h,pyib_list_value_ptrs[j][i],18);pyib_list_release(out);
        }
    }
    return h;
}

static uint64_t batch(const char *family,const char *mode,int64_t n,int passes,uint64_t *storage) {
    int kind=!strcmp(family,"ints")?1:!strcmp(family,"refs")?2:0,indexed=!strcmp(family,"indexed");
    int goose=strstr(mode,"goose")!=NULL,packed=strstr(mode,"packed_c")!=NULL,use_pins=strstr(mode,"pins")!=NULL;double list=0;int32_t id=-1,pin=-1;Packed p={0};
    if(goose){runtime_build(n,kind,indexed,use_pins);trace_goose=kind==2&&!use_pins;}
    else {
        if(packed){p.data=malloc(packed_room(n,kind));if(indexed)p.offsets=malloc((size_t)n*4);if(kind==2&&use_pins)p.pins=malloc((size_t)n*4);}
        else{list=pyib_list_new_reserved((int32_t)n);id=pyib_list_index(list);pin=pyib_gc_pin(list,5);}
        if(packed){for(int64_t i=0;i<n;i++){double x;int32_t tag;if(kind==2){x=bridge_ref_new(i);tag=4;}else scalar(i,kind,&x,&tag);packed_put(&p,x,tag);}}
        else{for(int64_t i=0;i<n;i++){double x;int32_t tag;if(kind==2){x=bridge_ref_new(i);tag=4;}else scalar(i,kind,&x,&tag);pyib_list_append(list,x,tag);}}
    }
    if(packed&&kind==2&&!use_pins)trace_packed=&p;
    *storage=goose?(uint64_t)runtime_storage():packed?p.used+p.pin_count*4+(indexed?(uint64_t)n*4:0):(uint64_t)pyib_list_capacities[id]*12;
    if(kind==2)force_gc();
    uint64_t h=goose?(!strcmp(family,"filter")?runtime_filter(passes):runtime_scan(passes)):
       (!strcmp(family,"filter")?c_filter(id,packed?&p:NULL,n,passes):c_scan(id,packed?&p:NULL,n,passes,indexed));
    if(goose)runtime_clear();else if(packed)packed_clear(&p);else{pyib_gc_unpin(pin);pyib_list_release(list);}
    trace_goose=0;trace_packed=NULL;
    if(kind==2)force_gc();return h;
}
/* UTF-8 and NUL are byte lengths here, matching the existing runtime. */
static const char *words[]={"alpha","b,c","quote\"x","line\nend","\r","\xc3\xa9\xf0\x9f\x99\x82","","nul\0end"};
static const int lens[]={5,3,7,8,1,6,0,7};
static double input_row(int64_t count,int fixture) {
    int n=fixture==1?0:fixture==2||fixture==3?1:(int)count;
    double row=pyib_list_new_reserved(n);
    for(int i=0;i<n;i++){int k=i%8;int none=fixture==3||(fixture==0&&i==n-1);double x=none?0:pyib_str_new(fixture==2?"":words[k],fixture==2?0:lens[k]);pyib_list_append(row,x,none?10:4);}
    return row;
}
double bridge_list_new(int64_t n){return pyib_list_new_reserved((int32_t)n);}
void bridge_list_text(double list,sl_u8 bytes){pyib_list_append(list,bridge_publish(bytes),4);}
static uint64_t owned_batch(const char *family,const char *mode,int64_t n,int passes,uint64_t *storage) {
    if(!strcmp(mode,"c"))return batch("refs",mode,n,passes,storage);
    int goose=!strcmp(mode,"goose"),roundtrip=!strcmp(family,"owned_roundtrip");
    uint8_t *bytes=NULL;uint64_t h=BASIS;
    if(goose){runtime_text_build(n);*storage=(uint64_t)runtime_text_storage();}
    else {bytes=malloc((size_t)n*17);for(int64_t i=0;i<n;i++){bytes[i*17]=16;text_word(i,(char *)bytes+i*17+1);}*storage=(uint64_t)n*17;}
    if(roundtrip){
        double list=goose?runtime_text_materialize():pyib_list_new_reserved((int32_t)n);
        if(!goose)for(int64_t i=0;i<n;i++)pyib_list_append(list,pyib_str_new((char *)bytes+i*17+1,16),4);
        int pin=pyib_gc_pin(list,5),id=pyib_list_index(list);
        if(goose)runtime_text_clear();else{free(bytes);bytes=NULL;}
        force_gc();h=c_scan(id,NULL,n,passes,0);pyib_gc_unpin(pin);pyib_list_release(list);force_gc();
    } else {
        force_gc();
        if(goose)h=runtime_text_scan(passes);
        else for(int pass=0;pass<passes;pass++)for(int64_t i=0;i<n;i++){uint64_t word=bytes_hash(BASIS,bytes+i*17+1,16);h=((h^4)*PRIME^word)*PRIME;}
        if(goose)runtime_text_clear();free(bytes);force_gc();
    }
    return h;
}
static uint64_t file_hash(const char *path,uint64_t *length) {
    FILE *f=fopen(path,"rb");assert(f);uint8_t buffer[65536];size_t got;uint64_t h=BASIS;*length=0;
    while((got=fread(buffer,1,sizeof buffer,f))){h=bytes_hash(h,buffer,got);*length+=got;}assert(!ferror(f));fclose(f);return h;
}
static uint64_t join(const char *mode,int64_t n,int passes,const char *output,int fixture,uint64_t *length,uint64_t *op_ns) {
    double row=input_row(n,fixture);int row_pin=pyib_gc_pin(row,5),id=pyib_list_index(row);
    const char sep[]="|\xc3\xa9|";double separator=pyib_str_new(sep,4);uint64_t h=BASIS;
    sl_f64 ids={pyib_list_value_ptrs[id],pyib_list_lengths[id]};sl_u8 bytes={(uint8_t *)sep,4};
    /* Join only strings. The generic fixture's final None belongs to CSV. */
    if(fixture==0&&n>0){double empty=pyib_str_new("",0);pyib_list_value_ptrs[id][n-1]=empty;pyib_list_tag_ptrs[id][n-1]=4;}
    for(int k=0;k<passes;k++){
        uint64_t start=ns();double out=!strcmp(mode,"c")?pyib_str_join(separator,row):!strcmp(mode,"goose_direct")?runtime_join_direct(ids,bytes):runtime_join_owned(ids,bytes);*op_ns+=ns()-start;
        *length=(uint64_t)pyib_str_length(out);h=bytes_hash(h,pyib_str_buffer(out),(size_t)*length);
        if(k==0&&output){FILE *f=fopen(output,"wb");assert(f);assert(fwrite(pyib_str_buffer(out),1,(size_t)*length,f)==*length);fclose(f);}
        pyib_str_release(out);
    }
    for(int i=0;i<pyib_list_lengths[id];i++)pyib_str_release(pyib_list_value_ptrs[id][i]);
    pyib_gc_unpin(row_pin);pyib_list_release(row);pyib_str_release(separator);return h;
}
typedef struct{char *data;size_t length,cap;} Buffer;
static void push(Buffer *b,char c){if(b->length==b->cap){b->cap=b->cap?b->cap*2:64;b->data=realloc(b->data,b->cap);assert(b->data);}b->data[b->length++]=c;}
static void c_csv_reuse(int32_t row,double file,int rows) {
    Buffer b={0};
    for(int r=0;r<rows;r++){
        b.length=0;int n=pyib_list_lengths[row];
        for(int i=0;i<n;i++){
            if(i)push(&b,',');int none=pyib_list_tag_ptrs[row][i]==10;const char *p=none?"":pyib_str_buffer(pyib_list_value_ptrs[row][i]);int len=none?0:pyib_str_length(pyib_list_value_ptrs[row][i]);int quote=n==1&&len==0;
            for(int j=0;j<len;j++)if(p[j]==','||p[j]=='"'||p[j]=='\r'||p[j]=='\n')quote=1;
            if(quote)push(&b,'"');for(int j=0;j<len;j++){if(quote&&p[j]=='"')push(&b,'"');push(&b,p[j]);}if(quote)push(&b,'"');
        }
        push(&b,'\r');push(&b,'\n');double line=pyib_str_new(b.data,(int32_t)b.length);pyib_file_write(file,line);bridge_poll();
    }
    free(b.data);
}
static uint64_t csv(const char *mode,int rows,const char *output,int fixture,uint64_t *length,uint64_t *op_ns) {
    assert(output);double row=input_row(12,fixture),path=pyib_str_new(output,(int32_t)strlen(output));
    double file=pyib_file_open_write(path,0),writer=pyib_csv_writer_new(file);
    int row_pin=pyib_gc_pin(row,5),writer_pin=pyib_gc_pin(writer,PYIB_TAG_CSVWRITER),id=pyib_list_index(row);
    uint64_t start=ns();
    if(!strcmp(mode,"c")){for(int i=0;i<rows;i++){pyib_csv_write_row(writer,row,',','"');bridge_poll();}}
    else if(!strcmp(mode,"c_reuse"))c_csv_reuse(id,file,rows);
    else{sl_f64 ids={pyib_list_value_ptrs[id],pyib_list_lengths[id]};sl_i32 tags={pyib_list_tag_ptrs[id],pyib_list_lengths[id]};if(!strcmp(mode,"goose_reuse"))runtime_csv_reuse(ids,tags,file,rows);else runtime_csv(ids,tags,file,rows);}
    *op_ns=ns()-start;pyib_file_close(file);pyib_gc_unpin(row_pin);pyib_gc_unpin(writer_pin);
    return file_hash(output,length);
}
static void selftest(void) {
    /* Shared child, mutation through an alias, and a self-cycle survive only
     * because the Goose owner roots the same real Pyib handle. */
    for(int mode=0;mode<4;mode++) {
        double child=pyib_list_new();int id=pyib_list_index(child);pyib_list_append(child,child,5);
        Packed p={0};double outer=0;int outer_pin=-1;
        if(mode==0){outer=pyib_list_new();pyib_list_append(outer,child,5);pyib_list_append(outer,child,5);outer_pin=pyib_gc_pin(outer,5);}
        else if(mode<=2){runtime_begin(1);runtime_root_mode(mode==1);assert(runtime_add(child,5)==0&&runtime_add(child,5)==0);trace_goose=mode==2;}
        else{p.data=malloc(18);packed_put(&p,child,5);packed_put(&p,child,5);trace_packed=&p;}
        force_gc();double left,right;
        if(mode==0){int j=pyib_list_index(outer);left=pyib_list_value_ptrs[j][0];right=pyib_list_value_ptrs[j][1];}
        else if(mode<=2){assert(runtime_tag(0)==5);left=runtime_payload(0);right=runtime_payload(1);}
        else {int32_t tag;packed_read(p.data,&left,&tag);assert(tag==5);packed_read(p.data+9,&right,&tag);}
        assert(left==child&&right==child);pyib_list_append(left,42,18);assert(pyib_list_lengths[pyib_list_index(right)]==2);
        if(mode==0){pyib_gc_unpin(outer_pin);pyib_list_release(outer);}else if(mode<=2)runtime_clear();else packed_clear(&p);
        trace_goose=0;trace_packed=NULL;force_gc();assert(pyib_list_capacities[id]==0);
    }
    runtime_begin(1);uint64_t nan_bits=UINT64_C(0x7ff800000000002a);double nan;memcpy(&nan,&nan_bits,8);
    assert(runtime_add(-0.0,0)==0&&runtime_add(nan,0)==0&&runtime_add(0,10)==0&&runtime_add(1,1)==0);
    assert(bridge_bits(runtime_payload(0))==UINT64_C(0x8000000000000000));assert(bridge_bits(runtime_payload(1))==nan_bits);
    assert(runtime_tag(2)==10&&runtime_tag(3)==1);assert(runtime_add(0,999)==-1);runtime_clear();
    Packed bits={0};bits.data=malloc(18);packed_put(&bits,-0.0,0);packed_put(&bits,nan,0);double x;int32_t tag;
    packed_read(bits.data,&x,&tag);assert(tag==0&&bridge_bits(x)==UINT64_C(0x8000000000000000));
    packed_read(bits.data+9,&x,&tag);assert(tag==0&&bridge_bits(x)==nan_bits);packed_clear(&bits);
    puts("{\"selftest\":true}");
}
#ifdef TRACK_ALLOC
extern void allocation_counts(uint64_t *out);
#else
static void allocation_counts(uint64_t *out){memset(out,0,6*sizeof(uint64_t));}
#endif
int main(int argc,char **argv) {
    assert(argc>=2);pyib_gc_init(NULL,NULL,0);pyib_region_enter();
    int goose=argc>2&&strstr(argv[2],"goose")!=NULL;
    if(goose||!strcmp(argv[1],"selftest"))goose_init(argc,argv);
    if(!strcmp(argv[1],"selftest")){selftest();return 0;}
    assert(argc>=5);const char *family=argv[1],*mode=argv[2];int64_t n=strtoll(argv[3],NULL,10);int passes=atoi(argv[4]),fixture=argc>6?atoi(argv[6]):0;const char *output=argc>5?argv[5]:NULL;
    assert(n>=0&&n<=8000000&&passes>0&&passes<=1000);uint64_t h,storage=0,length=0,op_ns=0;
    if(!strcmp(family,"join"))h=join(mode,n,passes,output,fixture,&length,&op_ns);
    else if(!strcmp(family,"csv"))h=csv(mode,(int)n,output,fixture,&length,&op_ns);
    else{uint64_t start=ns();h=!strncmp(family,"owned_",6)?owned_batch(family,mode,n,passes,&storage):batch(family,mode,n,passes,&storage);op_ns=ns()-start;length=(uint64_t)n;}
    uint64_t a[6];allocation_counts(a);
    printf("{\"digest\":\"%016" PRIx64 "\",\"length\":%" PRIu64 ",\"storage_bytes\":%" PRIu64 ",\"operation_ns\":%" PRIu64 ",\"alloc_calls\":{\"malloc\":%" PRIu64 ",\"calloc\":%" PRIu64 ",\"realloc\":%" PRIu64 ",\"free\":%" PRIu64 ",\"mmap\":%" PRIu64 ",\"munmap\":%" PRIu64 "}}\n",h,length,storage,op_ns,a[0],a[1],a[2],a[3],a[4],a[5]);
    return 0;
}
