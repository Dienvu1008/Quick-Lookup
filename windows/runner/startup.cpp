#include "startup.h"

#include <windows.h>

#include <appmodel.h>

namespace {

constexpr wchar_t kRunKey[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\Run";
constexpr wchar_t kValueName[] = L"QuickLookupDictionary";

std::wstring Command() {
  wchar_t path[MAX_PATH];
  DWORD n = GetModuleFileNameW(nullptr, path, MAX_PATH);
  return L"\"" + std::wstring(path, n) + L"\" " + kBackgroundFlag;
}

}  // namespace

bool IsPackaged() {
  UINT32 length = 0;
  return GetCurrentPackageFullName(&length, nullptr) !=
         APPMODEL_ERROR_NO_PACKAGE;
}

bool StartAtSignInEnabled() {
  if (IsPackaged()) return false;
  wchar_t value[MAX_PATH * 2];
  DWORD size = sizeof(value);
  if (RegGetValueW(HKEY_CURRENT_USER, kRunKey, kValueName, RRF_RT_REG_SZ,
                   nullptr, value, &size) != ERROR_SUCCESS) {
    return false;
  }
  // Another copy of the app (for example an old build folder) does not count.
  return Command() == value;
}

bool SetStartAtSignIn(bool enabled) {
  if (IsPackaged()) return false;
  HKEY key = nullptr;
  if (RegCreateKeyExW(HKEY_CURRENT_USER, kRunKey, 0, nullptr, 0, KEY_SET_VALUE,
                      nullptr, &key, nullptr) != ERROR_SUCCESS) {
    return false;
  }
  LSTATUS s;
  if (enabled) {
    std::wstring cmd = Command();
    s = RegSetValueExW(key, kValueName, 0, REG_SZ,
                       reinterpret_cast<const BYTE*>(cmd.c_str()),
                       static_cast<DWORD>((cmd.size() + 1) * sizeof(wchar_t)));
  } else {
    s = RegDeleteValueW(key, kValueName);
    if (s == ERROR_FILE_NOT_FOUND) s = ERROR_SUCCESS;
  }
  RegCloseKey(key);
  return s == ERROR_SUCCESS;
}
