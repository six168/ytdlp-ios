#ifndef CPYTHON_SUPPORT_H
#define CPYTHON_SUPPORT_H

#ifdef __cplusplus
extern "C" {
#endif

int YTDLPPythonIsInitialized(void);
int YTDLPInitializePython(
  const char *home,
  const char *stdlib_path,
  const char *dynamic_library_path,
  const char **error_message
);
int YTDLPAcquirePythonGIL(void);
void YTDLPReleasePythonGIL(int state);

#ifdef __cplusplus
}
#endif

#endif
