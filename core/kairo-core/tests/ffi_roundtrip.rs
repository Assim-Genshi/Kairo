use kairo_core::*;

#[test]
fn synthetic_project_editor_ffi_roundtrip() {
    assert_eq!(api_version(), 1);
    assert_eq!(schema_version(), 1);

    let tmp = std::env::temp_dir().join(format!("kairo-ffi-test-{}.glide", std::process::id()));
    let _ = std::fs::remove_dir_all(&tmp);
    let path_str = tmp.to_string_lossy().into_owned();

    let created = create_synthetic_project(path_str.clone(), 2.0, 640, 360).expect("create synthetic project");
    assert_eq!(created, path_str);

    let editor = EditorHandle::open(created).expect("open editor");
    assert!(editor.surface_id() > 0);
    assert!(editor.duration_ms() > 1000.0);

    let raw_json = editor.project_json().expect("project json");
    let mut parsed: serde_json::Value = serde_json::from_str(&raw_json).expect("valid json");
    assert_eq!(parsed["schema_version"].as_u64(), Some(1));

    // Mutate style padding and commit through FFI JSON path.
    parsed["data"]["style"]["padding"] = serde_json::json!(24.0);
    editor
        .commit_project_json(serde_json::to_string(&parsed).unwrap(), false)
        .expect("commit project");
    assert!(editor.can_undo());

    let updated: serde_json::Value = serde_json::from_str(&editor.project_json().unwrap()).unwrap();
    assert_eq!(updated["data"]["style"]["padding"].as_f64(), Some(24.0));

    // Verify undo & redo.
    editor.undo();
    assert!(editor.can_redo());
    editor.redo();
    assert!(editor.can_undo());

    // Timeline mutations.
    editor.seek_ms(500.0);
    let zoom_id = editor.add_zoom_at_playhead();
    assert!(zoom_id > 0);
    let mask_id = editor.add_mask_at_playhead();
    assert!(mask_id > 0);
    editor.split_at_playhead();

    // Offscreen Metal frame render.
    let rgba = editor.render_frame_rgba(500.0, 320, 180).expect("render frame");
    assert_eq!(rgba.len(), 320 * 180 * 4);
    assert!(rgba.iter().any(|&b| b != 0));

    let tick = editor.tick();
    assert!(tick.duration_ms > 1000.0);

    drop(editor);
    let _ = std::fs::remove_dir_all(&tmp);
}
