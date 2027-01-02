/* The stock compiler ties dynamic replacement to Swift 5.1's availability,
 * which 32-bit iOS never reaches, so it calls the entry points of the
 * back-deployment library. The runtime here is bundled and has the real ones,
 * with the same signatures; these forward to them. builtins.sh adds this object
 * to the archive every link is given. A compiler with the Availability.cpp
 * change calls the runtime's directly and does not need it. */
extern char *swift_getFunctionReplacement(char **ReplFnPtr, char *CurrFn);
extern char *swift_getOrigOfReplaceable(char **OrigFnPtr);
__attribute__((visibility("hidden"))) char *swift_getFunctionReplacement50(char **ReplFnPtr, char *CurrFn) { return swift_getFunctionReplacement(ReplFnPtr, CurrFn); }
__attribute__((visibility("hidden"))) char *swift_getOrigOfReplaceable50(char **OrigFnPtr) { return swift_getOrigOfReplaceable(OrigFnPtr); }
