#include "CPythonSupport.h"

#include <Python/Python.h>
#include <stdlib.h>
#include <string.h>

static char ytdlp_python_error[1024];

static int set_error(const char *message, const char **error_message) {
  const char *safe_message = message == NULL ? "Unknown Python initialization error" : message;
  strncpy(ytdlp_python_error, safe_message, sizeof(ytdlp_python_error) - 1);
  ytdlp_python_error[sizeof(ytdlp_python_error) - 1] = '\0';
  if (error_message != NULL) {
    *error_message = ytdlp_python_error;
  }
  return -1;
}

int YTDLPPythonIsInitialized(void) {
  return Py_IsInitialized();
}

int YTDLPInitializePython(
  const char *home,
  const char *stdlib_path,
  const char *dynamic_library_path,
  const char **error_message
) {
  if (Py_IsInitialized()) {
    return 0;
  }
  if (home == NULL || stdlib_path == NULL || dynamic_library_path == NULL) {
    return set_error("Python resource paths are missing", error_message);
  }

  PyConfig config;
  PyConfig_InitIsolatedConfig(&config);
  config.write_bytecode = 0;
  config.install_signal_handlers = 0;
  config.user_site_directory = 0;
  config.module_search_paths_set = 1;

  PyStatus status = PyConfig_SetBytesString(&config, &config.home, home);
  if (!PyStatus_Exception(status)) {
    wchar_t *stdlib_wide = Py_DecodeLocale(stdlib_path, NULL);
    wchar_t *dynamic_library_wide = Py_DecodeLocale(dynamic_library_path, NULL);
    if (stdlib_wide == NULL || dynamic_library_wide == NULL) {
      PyMem_RawFree(stdlib_wide);
      PyMem_RawFree(dynamic_library_wide);
      PyConfig_Clear(&config);
      return set_error("Unable to decode Python resource paths", error_message);
    }
    status = PyWideStringList_Append(&config.module_search_paths, stdlib_wide);
    if (!PyStatus_Exception(status)) {
      status = PyWideStringList_Append(&config.module_search_paths, dynamic_library_wide);
    }
    PyMem_RawFree(stdlib_wide);
    PyMem_RawFree(dynamic_library_wide);
  }

  if (!PyStatus_Exception(status)) {
    status = Py_InitializeFromConfig(&config);
  }
  PyConfig_Clear(&config);

  if (PyStatus_Exception(status)) {
    return set_error(status.err_msg, error_message);
  }
  if (!Py_IsInitialized()) {
    return set_error("Python did not enter the initialized state", error_message);
  }
  (void)PyEval_SaveThread();
  return 0;
}

int YTDLPAcquirePythonGIL(void) {
  return (int)PyGILState_Ensure();
}

void YTDLPReleasePythonGIL(int state) {
  PyGILState_Release((PyGILState_STATE)state);
}
