#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
void * genesis_load(const char * path);
void genesis_destroy(void * handle);
void genesis_stop(void * handle);
typedef void (*genesis_progress_fn)(void * user, const char * bytes, size_t count);
void genesis_prepare(void * handle);
int genesis_generate(void * handle, const char * prompt, char * out, size_t cap, int output_limit, int deterministic, genesis_progress_fn progress, void * user);
#ifdef __cplusplus
}
#endif
