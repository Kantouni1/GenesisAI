#include "Bridge.h"
#include "llama.h"
#include <algorithm>
#include <atomic>
#include <mutex>
#include <vector>
#include <string>
#include <cstring>
#include <memory>
#include <chrono>
#include <thread>
#include <TargetConditionals.h>
struct MindEngine { llama_model * model; std::atomic<bool> cancelled{false}; };
static std::once_flag init;
void * genesis_load(const char * path) {
    std::call_once(init, []{ llama_backend_init(); });
    auto p = llama_model_default_params(); p.n_gpu_layers = 0;
    auto * model = llama_model_load_from_file(path,p);
    if (!model) return nullptr;
    return new MindEngine{model};
}
void genesis_destroy(void * h) { if(h) { auto * e = static_cast<MindEngine*>(h); llama_model_free(e->model); delete e; } }
void genesis_stop(void * h) { if(h) static_cast<MindEngine*>(h)->cancelled.store(true); }
void genesis_prepare(void * h) { if(h) static_cast<MindEngine*>(h)->cancelled.store(false); }
int genesis_generate(void * h, const char * prompt, char * out, size_t cap, int output_limit, int deterministic, genesis_progress_fn progress, void * user) {
    if(!h || !prompt || !out || cap < 2) return -1;
    out[0]=0;
    auto * e = static_cast<MindEngine*>(h);
    if(e->cancelled.load()) return -4;
    auto params=llama_context_default_params(); params.n_ctx=2048; params.n_batch=128; params.n_ubatch=128;
    // Keep decode conservative on older iPhones; allow limited parallel prefill.
    const unsigned cores=std::max(1u,std::thread::hardware_concurrency());
    #if TARGET_OS_SIMULATOR
    params.n_threads=static_cast<int>(std::min(4u,cores));
    params.n_threads_batch=static_cast<int>(std::min(6u,cores));
    #else
    params.n_threads=static_cast<int>(std::min(2u,cores));
    params.n_threads_batch=static_cast<int>(std::min(4u,cores));
    #endif
    std::unique_ptr<llama_context,decltype(&llama_free)> ctx(llama_init_from_model(e->model,params),llama_free);
    if(!ctx) return -2;
    auto * vocab=llama_model_get_vocab(e->model);
    const int maxOutput=std::max(16,std::min(output_limit,384));
    std::vector<llama_token> tokens(2048-maxOutput-8);
    int n=llama_tokenize(vocab,prompt,(int)strlen(prompt),tokens.data(),(int)tokens.size(),false,true);
    if(n<=0) return -3;
    for(int i=0;i<n;i+=128) {
        if(e->cancelled.load()) return -4;
        int count=std::min(128,n-i);
        if(llama_decode(ctx.get(),llama_batch_get_one(tokens.data()+i,count))) return -5;
    }
    std::unique_ptr<llama_sampler,decltype(&llama_sampler_free)> sampler(llama_sampler_chain_init(llama_sampler_chain_default_params()),llama_sampler_free);
    if(!sampler) return -6;
    if(deterministic) {
        llama_sampler_chain_add(sampler.get(),llama_sampler_init_greedy());
    } else {
    llama_sampler_chain_add(sampler.get(), llama_sampler_init_top_k(30));
    llama_sampler_chain_add(sampler.get(), llama_sampler_init_top_p(0.85f, 1));
    llama_sampler_chain_add(sampler.get(), llama_sampler_init_temp(0.65f));
    llama_sampler_chain_add(sampler.get(), llama_sampler_init_dist(LLAMA_DEFAULT_SEED));
    }
    std::string result;
    auto last=std::chrono::steady_clock::now();
    std::vector<llama_token> generated;
    for(int i=0;i<maxOutput;i++) {
        if(e->cancelled.load()) return -4;
        auto token=llama_sampler_sample(sampler.get(),ctx.get(),-1);
        if(llama_vocab_is_eog(vocab,token)) break;
        generated.push_back(token);
        // Stop pathological repeated token blocks, not ordinary word repetitions.
        bool looping=false;
        for(size_t width=4; width<=16 && width*3<=generated.size(); ++width) {
            auto end=generated.end();
            if(std::equal(end-width,end,end-2*width) && std::equal(end-width,end,end-3*width)) {looping=true;break;}
        }
        if(looping) break;
        char piece[512]; int len=llama_token_to_piece(vocab,token,piece,sizeof(piece),0,false);
        if(len<0 || result.size()+(size_t)len>=cap) break;
        result.append(piece,len);
        const auto now=std::chrono::steady_clock::now();
        if(progress && now-last>=std::chrono::milliseconds(100)) {progress(user,result.data(),result.size());last=now;}
        if(i+1<maxOutput && llama_decode(ctx.get(),llama_batch_get_one(&token,1))) return -5;
    }
    if(e->cancelled.load()) return -4;
    if(progress && !result.empty()) progress(user,result.data(),result.size());
    memcpy(out,result.data(),result.size()); out[result.size()]=0;
    return (int)result.size();
}
