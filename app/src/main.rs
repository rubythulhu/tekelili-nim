// Tekelili Desktop - Minimal Tauri Shell
// Connects to existing tekelili server on localhost:24608

#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use tauri::Manager;

#[tauri::command]
fn get_server_url() -> String {
    "http://localhost:24608".to_string()
}

fn main() {
    tauri::Builder::default()
        .plugin(tauri_plugin_window_state::Builder::new().build())
        .invoke_handler(tauri::generate_handler![get_server_url])
        .setup(|app| {
            let window = app.get_webview_window("main").unwrap();
            
            // Configure window
            window.set_title("Tekelili Agent Platform")?;
            
            #[cfg(debug_assertions)]
            window.open_devtools();
            
            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}