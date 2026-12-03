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

    // Verify stored low-quality first-frame preview.jpg exists and loads cleanly.
    let preview_file = tmp.join("preview.jpg");
    assert!(preview_file.exists(), "expected stored preview.jpg in synthetic project");
    let preview_bytes = render_project_thumbnail_png(created.clone(), 640).expect("load stored preview");
    assert!(preview_bytes.len() > 256);
    assert_eq!(&preview_bytes[0..2], &[0xFF, 0xD8], "stored preview should be a JPEG");

    // Verify legacy backfill when preview.jpg is missing.
    std::fs::remove_file(&preview_file).expect("remove preview.jpg");
    assert!(!preview_file.exists());
    let backfilled = render_project_thumbnail_png(created.clone(), 640).expect("backfill preview");
    assert_eq!(&backfilled[0..2], &[0xFF, 0xD8]);
    assert!(preview_file.exists(), "backfill should persist preview.jpg");

    let editor = EditorHandle::open(created).expect("open editor");
    assert!(editor.surface_id() > 0);
    assert!(editor.duration_ms() > 1000.0);

    let raw_json = editor.project_json().expect("project json");
    let mut parsed: serde_json::Value = serde_json::from_str(&raw_json).expect("valid json");
    assert_eq!(parsed["schema_version"].as_u64(), Some(1));

    // Mutate style padding and switch wallpapers through FFI JSON path, verifying GPU wallpaper changes.
    parsed["data"]["style"]["padding"] = serde_json::json!(24.0);
    parsed["data"]["style"]["background"] = serde_json::json!({ "type": "wallpaper", "id": "aurora" });
    editor
        .commit_project_json(serde_json::to_string(&parsed).unwrap(), false)
        .expect("commit aurora wallpaper");
    let aurora_frame = editor.render_frame_rgba(0.0, 320, 180).expect("render aurora");

    parsed["data"]["style"]["background"] = serde_json::json!({ "type": "wallpaper", "id": "sunset" });
    editor
        .commit_project_json(serde_json::to_string(&parsed).unwrap(), false)
        .expect("commit sunset wallpaper");
    let sunset_frame = editor.render_frame_rgba(0.0, 320, 180).expect("render sunset");
    assert_ne!(aurora_frame, sunset_frame, "GPU wallpaper switch must visibly change the rendered frame");

    parsed["data"]["style"]["background_blur"] = serde_json::json!(24.0);
    editor
        .commit_project_json(serde_json::to_string(&parsed).unwrap(), false)
        .expect("commit wallpaper blur");
    let blurred_sunset = editor.render_frame_rgba(0.0, 320, 180).expect("render blurred sunset");
    assert_ne!(sunset_frame, blurred_sunset, "GPU mipmapped wallpaper blur must visibly soften the frame");

    // Persist updated preview thumbnail on demand.
    editor.save_preview_thumbnail();
    let updated_preview = std::fs::read(&preview_file).expect("read updated preview.jpg");
    assert_eq!(&updated_preview[0..2], &[0xFF, 0xD8]);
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
