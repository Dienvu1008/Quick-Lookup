#ifndef RUNNER_STARTUP_H_
#define RUNNER_STARTUP_H_

#include <string>

// Start at sign-in for unpackaged builds: a value under
// HKCU\Software\Microsoft\Windows\CurrentVersion\Run that starts the app with
// --background. MSIX builds use a StartupTask in the package manifest, which
// the user turns on in Windows Settings; IsPackaged() tells which applies.
bool IsPackaged();
bool StartAtSignInEnabled();
bool SetStartAtSignIn(bool enabled);

// The command-line flag the Run value passes.
constexpr wchar_t kBackgroundFlag[] = L"--background";

#endif  // RUNNER_STARTUP_H_
