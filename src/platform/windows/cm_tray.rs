use super::{wide_string, FLUTTER_RUNNER_WIN32_WINDOW_CLASS};
use std::{io, ptr};
use winapi::{
    shared::windef::HWND,
    um::winuser::{
        FindWindowExW, GetPropW, SetForegroundWindow, SetWindowTextW, ShowWindow, SW_RESTORE,
    },
};

pub(crate) fn register_tray_window(hwnd: HWND) -> io::Result<()> {
    // The runner uses this title to verify that its tray menu is available.
    let title = wide_string(&format!(
        "RustDesk.ConnectionManagerTray.{}",
        crate::get_app_name()
    ));
    if unsafe { SetWindowTextW(hwnd, title.as_ptr()) } == 0 {
        return Err(io::Error::last_os_error());
    }
    Ok(())
}

pub(crate) fn show_connection_manager() {
    let class = wide_string(FLUTTER_RUNNER_WIN32_WINDOW_CLASS);
    // The visible title changes with the selected peer.
    let property = wide_string(&format!(
        "RustDesk.ConnectionManager.{}",
        crate::get_app_name()
    ));
    let mut hwnd = ptr::null_mut();
    loop {
        unsafe {
            hwnd = FindWindowExW(ptr::null_mut(), hwnd, class.as_ptr(), ptr::null());
            if hwnd.is_null() {
                return;
            }
            if !GetPropW(hwnd, property.as_ptr()).is_null() {
                ShowWindow(hwnd, SW_RESTORE);
                SetForegroundWindow(hwnd);
                return;
            }
        }
    }
}
