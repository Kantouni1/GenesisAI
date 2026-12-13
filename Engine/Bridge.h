#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
void * genesis_load(const char * path);
void genesis_destroy(void * handle);
void genesis_stop(void * handle);
int genesis_generate(void * handle, const char * prompt, char * out, size_t cap);
#ifdef __cplusplus
}
#endif
